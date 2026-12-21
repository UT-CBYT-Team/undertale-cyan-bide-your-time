# ============================================================================
# 文件：AutoLoad/GameData/game_data.gd
# 作用：全局玩家档案与存档读写（Autoload：GameData）。
# 读码提示：玩家数值、装备、物品、电话都集中在这个单例中。
# 读码提示：存档使用 ConfigFile 写到 user://save.ini，并通过 format_version 处理新旧格式兼容；装备与物品只保存 ID，读档时经 ItemDB / TelephoneDB 重新创建实例。
# ============================================================================
#
extends Node


# 存档路径：user:// 由 Godot 映射到用户数据目录。
const SAVE_PATH : String = "user://save.ini"
# 先写临时文件并验证可读，再替换正式存档，避免写入中断破坏旧存档。
const SAVE_TMP_PATH : String = "user://save.ini.tmp"
# 损坏存档备份路径前缀：只有玩家显式开始新游戏时才重命名原存档，防止直接覆盖。
const CORRUPT_SAVE_BACKUP_PATH : String = "user://save.ini.corrupt"
# 替换正式存档时的临时旧档路径：先备份旧档再重命名新档，兼容不支持覆盖式重命名的平台。
const SAVE_BAK_PATH : String = "user://save.ini.bak"
# 存档文件大小上限（字节）：避免解析超大存档耗尽内存或导致启动卡顿。
const MAX_SAVE_FILE_BYTES : int = 64 * 1024
# 存档格式版本：缺少 format_version 的旧存档按旧格式兼容读取，当前版本写出新的格式版本。
const SAVE_FORMAT_VERSION : int = 2
const LEGACY_SAVE_FORMAT_VERSION : int = 1
# 存档 info 章节的字段白名单；未知字段与未知区段只在较新格式版本中保留。
const SAVE_INFO_REQUIRED_KEYS = ["name", "lv", "maxhp", "hp", "exp", "next", "gold", "at", "df", "time", "room"]
const SAVE_INFO_KNOWN_KEYS = ["name", "lv", "maxhp", "hp", "exp", "next", "gold", "at", "df", "time", "room", "armor", "weapon", "format_version"]
const SAVE_CONTAINER_SECTIONS = ["inventory", "box_inventory", "telephone"]
# 标题画面不累计游戏时长，只有实际游戏场景才计时。
const TITLE_SCENE_PATH : String = "res://Scenes/Menu/menu.tscn"

# 读档失败时发出，并保持 save_load_error / 覆盖保护直到显式调用 start_new_game()。
signal save_load_failed(error: Error)
var save_load_error : Error = OK
var _save_write_blocked : bool = false
# 当前内存中存档的格式版本，以及来自较新版本、当前版本不认识的字段/区段值（保存时原样写回，避免降级丢失）。
var _save_format_version : int = SAVE_FORMAT_VERSION
var _preserved_save_entries : Dictionary = {}


# 玩家基础属性：名字、等级、生命、经验、金币、攻防、游玩时间与所在房间。
var player_name : String = "ELENA"
var player_lv : float = 1.0
var player_maxhp : float = 20.0
var player_hp : float = 18.0
var player_exp : float = 0.0
var player_next : float = 10.0
var player_gold : float = 0.0
var player_at : float = 10.0
var player_df : float = 0.0
var player_time : float = 0.0
var player_room : String = ""
# 电话数据：电话对象数组与两个容量计数（已用数量和上限）。
var player_telephone : Array[BaseTelephone] = []
var player_telephone_capacity : int = 0
var player_max_telephone_capacity : int = 7
var player_previous_name : String = "PLAYER"
var player_previous_lv : float = 1.0
var player_previous_time : float = 0.0
var player_previous_room : String = ""
# 背包上限：物品栏 8 格、箱子 10 格；下面两个 capacity 变量记录已占用槽位数。
var player_max_inventory_capacity : int = 8
var player_max_box_inventory_capacity : int = 10
var player_inventory_capacity : int = 0
var player_box_inventory_capacity : int = 0
# 当前装备：保存的是 BaseItem 引用；武器/防具的加成由 _get_value() 提供。
var player_armor : BaseItem = null
var player_weapon : BaseItem = null
var player_inventory : Array[BaseItem] = []
var player_box_inventory : Array[BaseItem] = []


# 全屏属性：setter 直接调用 DisplayServer.window_set_mode。
var is_fullscreen : bool = false:
	set(value):
		if value :
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		is_fullscreen = value


# 初始化固定长度的物品栏、箱子和电话数组，空槽保持为 null。
func _init() -> void:
	player_inventory.resize(player_max_inventory_capacity)
	player_box_inventory.resize(player_max_box_inventory_capacity)
	player_telephone.resize(player_max_telephone_capacity)


# 仅在非标题画面的游戏场景中累加游玩时间（秒），供存档界面显示。
func _process(delta : float) -> void:
	if _is_playtime_active() :
		player_time += delta


# 当前场景处于实际游戏流程时计时；标题画面与尚未进入场景时不计时。
func _is_playtime_active() -> bool:
	var tree : SceneTree = get_tree()
	if tree == null :
		return false
	var current : Node = tree.current_scene
	if current == null :
		return false
	return current.scene_file_path != TITLE_SCENE_PATH


# 清空三个容器并重新建满空槽，同时把已用容量计数归零。
func _reset_containers() -> void:
	player_inventory.clear()
	player_inventory.resize(player_max_inventory_capacity)
	player_box_inventory.clear()
	player_box_inventory.resize(player_max_box_inventory_capacity)
	player_telephone.clear()
	player_telephone.resize(player_max_telephone_capacity)
	player_inventory_capacity = 0
	player_box_inventory_capacity = 0
	player_telephone_capacity = 0


# 按当前数组中有效对象的数量重算已用容量计数；不移动槽位，保留调用方指定的栏位位置（UI 通过有效槽位列表遍历）。
func _refresh_capacities() -> void:
	player_inventory_capacity = _count_valid(player_inventory)
	player_box_inventory_capacity = _count_valid(player_box_inventory)
	player_telephone_capacity = _count_valid(player_telephone)


# 统计数组里有效（非 null 且未被释放）的对象数量。
func _count_valid(items : Array) -> int:
	var count : int = 0
	for item in items :
		if is_instance_valid(item) :
			count += 1
	return count


# 把当前数值、装备 ID、物品 ID、电话 ID 写入临时 INI，验证可读后再替换正式存档；只有成功后才更新 previous_* 字段并返回 OK。
func save_file() -> Error:
	if _save_write_blocked :
		push_warning("存档读取失败后的保护状态：请先处理损坏存档或调用 start_new_game() 再保存。")
		return ERR_FILE_CANT_WRITE
	# 正式存档缺失但存在替换备份：这是上次中断/恢复失败留下的唯一可恢复副本，禁止后续保存覆盖它。
	if !FileAccess.file_exists(SAVE_PATH) and FileAccess.file_exists(SAVE_BAK_PATH) :
		_save_write_blocked = true
		save_load_error = ERR_FILE_CORRUPT
		push_warning("检测到未恢复的旧存档备份，已阻止保存并保留 %s。" % SAVE_BAK_PATH)
		return ERR_FILE_CANT_WRITE
	var config : ConfigFile = ConfigFile.new()
	config.set_value("info", "format_version", _save_format_version)
	config.set_value("info", "name", player_name)
	config.set_value("info", "lv", player_lv)
	config.set_value("info", "maxhp", player_maxhp)
	config.set_value("info", "hp", player_hp)
	config.set_value("info", "exp", player_exp)
	config.set_value("info", "next", player_next)
	config.set_value("info", "gold", player_gold)
	config.set_value("info", "at", player_at)
	config.set_value("info", "df", player_df)
	config.set_value("info", "time", player_time)
	config.set_value("info", "room", player_room)
	
	if is_instance_valid(player_armor) :
		config.set_value("info", "armor", player_armor._get_id())
	if is_instance_valid(player_weapon) :
		config.set_value("info", "weapon", player_weapon._get_id())
	
	for i : int in player_inventory.size() :
		if is_instance_valid(player_inventory[i]) :
			config.set_value("inventory", str(i), player_inventory[i]._get_id())
	
	for i : int in player_box_inventory.size() :
		if is_instance_valid(player_box_inventory[i]) :
			config.set_value("box_inventory", str(i), player_box_inventory[i]._get_id())
	
	for i : int in player_telephone.size() :
		if is_instance_valid(player_telephone[i]) :
			config.set_value("telephone", str(i), player_telephone[i]._get_id())

	# 写回较新版本存档中当前版本不认识的字段/区段/槽位，保证降级运行时不会静默丢弃它们。
	for section : String in _preserved_save_entries :
		var entries : Dictionary = _preserved_save_entries[section]
		for key : String in entries :
			config.set_value(section, key, entries[key])

	var dir : DirAccess = DirAccess.open("user://")
	if dir == null :
		return ERR_FILE_CANT_OPEN
	var write_error : Error = config.save(SAVE_TMP_PATH)
	if write_error != OK :
		dir.remove(SAVE_TMP_PATH.get_file())
		push_warning("保存临时存档失败：%s (%s)" % [error_string(write_error), SAVE_TMP_PATH])
		return write_error
	var verify_config : ConfigFile = ConfigFile.new()
	if verify_config.load(SAVE_TMP_PATH) != OK or !_is_valid_save_config(verify_config) :
		dir.remove(SAVE_TMP_PATH.get_file())
		push_warning("临时存档校验失败，已保留原存档。")
		return ERR_FILE_CORRUPT
	# 先把旧存档重命名为临时备份，再把校验过的新档重命名到正式路径；避免依赖会失败的覆盖式重命名。
	var backup_created : bool = false
	if FileAccess.file_exists(SAVE_PATH) :
		dir.remove(SAVE_BAK_PATH.get_file())
		var backup_error : Error = dir.rename(SAVE_PATH.get_file(), SAVE_BAK_PATH.get_file())
		if backup_error != OK :
			dir.remove(SAVE_TMP_PATH.get_file())
			push_warning("备份原存档失败：%s (%s)" % [error_string(backup_error), SAVE_PATH])
			return backup_error
		backup_created = true
	var rename_error : Error = dir.rename(SAVE_TMP_PATH.get_file(), SAVE_PATH.get_file())
	if rename_error != OK :
		if backup_created :
			var restore_error : Error = dir.rename(SAVE_BAK_PATH.get_file(), SAVE_PATH.get_file())
			if restore_error != OK :
				_save_write_blocked = true
				save_load_error = restore_error
				push_warning("恢复原存档失败：%s (%s)；已阻止后续保存并保留旧存档备份。" % [error_string(restore_error), SAVE_BAK_PATH])
		dir.remove(SAVE_TMP_PATH.get_file())
		push_warning("替换存档失败：%s (%s)" % [error_string(rename_error), SAVE_PATH])
		return rename_error
	if backup_created :
		dir.remove(SAVE_BAK_PATH.get_file())
	
	player_previous_name = player_name
	player_previous_lv = player_lv
	player_previous_time = player_time
	player_previous_room = player_room
	return OK


# 返回当前是否因读档失败而禁止覆盖原存档。
func is_save_write_blocked() -> bool:
	return _save_write_blocked


# 只重置玩家数值、上次存档信息与装备引用，不清空容器。
func _reset_stats_to_defaults() -> void:
	player_name = "ELENA"
	player_lv = 1.0
	player_maxhp = 20.0
	player_hp = 18.0
	player_exp = 0.0
	player_next = 10.0
	player_gold = 0.0
	player_at = 10.0
	player_df = 0.0
	player_time = 0.0
	player_room = ""
	player_previous_name = "PLAYER"
	player_previous_lv = 1.0
	player_previous_time = 0.0
	player_previous_room = ""
	player_armor = null
	player_weapon = null
	_save_format_version = SAVE_FORMAT_VERSION
	_preserved_save_entries.clear()


# 把玩家数值、装备与容器恢复为全新游戏默认值，并发放初始物品。
func _reset_player_defaults() -> void:
	_reset_stats_to_defaults()
	_reset_containers()
	_grant_initial_items()


# 返回一个尚未占用的损坏存档备份路径，保留既有备份不删除。
func _next_backup_path() -> String:
	if !FileAccess.file_exists(CORRUPT_SAVE_BACKUP_PATH) :
		return CORRUPT_SAVE_BACKUP_PATH
	for i : int in range(1, 1000) :
		var candidate : String = "%s.%d" % [CORRUPT_SAVE_BACKUP_PATH, i]
		if !FileAccess.file_exists(candidate) :
			return candidate
	return "%s.%d" % [CORRUPT_SAVE_BACKUP_PATH, Time.get_ticks_usec()]


# 显式开始新游戏：清除可能残留的替换备份/临时存档，默认把现有存档（例如损坏存档）重命名为不覆盖既有备份的备份文件后重置全部玩家数据并解除保存保护。
func start_new_game(backup_existing_save : bool = true) -> Error:
	var dir : DirAccess = DirAccess.open("user://")
	if dir == null :
		return ERR_FILE_CANT_OPEN
	# 开始新游戏即放弃旧进度：清除旧的替换备份与临时档，避免玩家未保存新档就退出时旧备份在下次启动被自动恢复。
	for stale_path : String in [SAVE_BAK_PATH, SAVE_TMP_PATH] :
		if FileAccess.file_exists(stale_path) :
			var remove_error : Error = dir.remove(stale_path.get_file())
			if remove_error != OK :
				return remove_error
	if backup_existing_save and FileAccess.file_exists(SAVE_PATH) :
		var backup_path : String = _next_backup_path()
		var rename_error : Error = dir.rename(SAVE_PATH.get_file(), backup_path.get_file())
		if rename_error != OK :
			return rename_error
	_reset_player_defaults()
	_save_write_blocked = false
	save_load_error = OK
	return OK

# 读取数值字段：类型不是数值时回退到默认值，避免损坏存档触发类型错误。
func _read_float(config : ConfigFile, section : String, key : String, default_value : float) -> float:
	var value = config.get_value(section, key, default_value)
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT :
		return float(value)
	return default_value


# 读取字符串字段：类型不是字符串/StringName 时回退到默认值。
func _read_string(config : ConfigFile, section : String, key : String, default_value : String) -> String:
	var value = config.get_value(section, key, default_value)
	if typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME :
		return str(value)
	return default_value


# 检查字段是否为有限数值 / 字符串；NaN 与无穷大会破坏游戏状态，不能通过存档校验。
func _is_number(value : Variant) -> bool:
	if typeof(value) == TYPE_INT :
		return true
	if typeof(value) == TYPE_FLOAT :
		return is_finite(float(value))
	return false


func _is_text(value : Variant) -> bool:
	return typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME


# 返回容器章节的固定槽位上限。
func _container_slot_limit(section : String) -> int:
	match section :
		"inventory" :
			return player_max_inventory_capacity
		"box_inventory" :
			return player_max_box_inventory_capacity
		"telephone" :
			return player_max_telephone_capacity
	return 0


# 容器键必须是非负十进制规范写法且在槽位上限内，确保所有条目都会被读档流程加载而不是被静默丢弃。
func _is_slot_key(key : String, limit : int) -> bool:
	if key.is_empty() or !key.is_valid_int() :
		return false
	var slot : int = key.to_int()
	if slot < 0 or slot >= limit :
		return false
	return str(slot) == key


# 解析存档格式版本：缺少 format_version 的旧存档按旧格式兼容读取；非法版本（非正整数）返回 0。
func _get_save_format_version(config : ConfigFile) -> int:
	if !config.has_section_key("info", "format_version") :
		return LEGACY_SAVE_FORMAT_VERSION
	var value = config.get_value("info", "format_version")
	if typeof(value) == TYPE_INT :
		return int(value) if int(value) >= 1 else 0
	if typeof(value) == TYPE_FLOAT and is_finite(float(value)) \
		and float(value) >= 1.0 and floorf(float(value)) == float(value) :
		return int(value)
	return 0


# 校验存档配置：全部 info 必写字段必须存在、类型正确且数值范围合法；容器键必须在固定槽位范围内且值为字符串。
# 版本不高于当前格式时拒绝未知字段/区段，避免下次保存静默丢失；较新格式版本允许未知字段/区段与额外槽位，并在保存时原样保留。
func _is_valid_save_config(config : ConfigFile) -> bool:
	if !config.has_section("info") :
		return false
	var format_version : int = _get_save_format_version(config)
	if format_version < LEGACY_SAVE_FORMAT_VERSION :
		return false
	var allow_unknown : bool = format_version > SAVE_FORMAT_VERSION
	for key : String in config.get_section_keys("info") :
		if !SAVE_INFO_KNOWN_KEYS.has(key) and !allow_unknown :
			return false
	for key : String in SAVE_INFO_REQUIRED_KEYS :
		if !config.has_section_key("info", key) :
			return false
	for section : String in config.get_sections() :
		if section not in ["info", "inventory", "box_inventory", "telephone"] and !allow_unknown :
			return false
	var name_value = config.get_value("info", "name")
	var room_value = config.get_value("info", "room")
	if !_is_text(name_value) or !_is_text(room_value) :
		return false
	var maxhp_value = config.get_value("info", "maxhp")
	if !_is_number(maxhp_value) or float(maxhp_value) <= 0.0 :
		return false
	var hp_value = config.get_value("info", "hp")
	if !_is_number(hp_value) or float(hp_value) < 0.0 or float(hp_value) > float(maxhp_value) :
		return false
	var lv_value = config.get_value("info", "lv")
	if !_is_number(lv_value) or float(lv_value) < 1.0 :
		return false
	for key : String in ["exp", "next", "gold", "at", "df", "time"] :
		var value = config.get_value("info", key)
		if !_is_number(value) or float(value) < 0.0 :
			return false
	for key : String in ["armor", "weapon"] :
		if config.has_section_key("info", key) and !_is_text(config.get_value("info", key)) :
			return false
	for section : String in ["inventory", "box_inventory", "telephone"] :
		if config.has_section(section) :
			var limit : int = _container_slot_limit(section)
			for key : String in config.get_section_keys(section) :
				if !_is_slot_key(key, limit) :
					if !allow_unknown :
						return false
					continue
				if !_is_text(config.get_value(section, key)) :
					return false
	return true


# 收集较新版本存档中当前版本不认识的字段、区段与容器键，保存时原样写回，避免降级覆盖时丢失数据。
func _collect_preserved_save_entries(config : ConfigFile, format_version : int) -> Dictionary:
	var preserved : Dictionary = {}
	if format_version <= SAVE_FORMAT_VERSION :
		return preserved
	for section : String in config.get_sections() :
		if section == "info" :
			for key : String in config.get_section_keys(section) :
				if !SAVE_INFO_KNOWN_KEYS.has(key) :
					_preserve_save_entry(preserved, section, key, config.get_value(section, key))
		elif section in SAVE_CONTAINER_SECTIONS :
			var limit : int = _container_slot_limit(section)
			for key : String in config.get_section_keys(section) :
				if !_is_slot_key(key, limit) :
					_preserve_save_entry(preserved, section, key, config.get_value(section, key))
		else :
			for key : String in config.get_section_keys(section) :
				_preserve_save_entry(preserved, section, key, config.get_value(section, key))
	return preserved


func _preserve_save_entry(preserved : Dictionary, section : String, key : String, value) -> void:
	if !preserved.has(section) :
		preserved[section] = {}
	var entries : Dictionary = preserved[section]
	entries[key] = value


# 读取 INI 并恢复玩家数据。没有存档时返回 OK 并保持当前状态；若存在未完成替换留下的备份则先恢复它；读档失败（解析失败、超大文件、字段缺失/类型或范围非法、存在无法识别的物品 ID）时记录错误、发出信号并阻止覆盖原存档，直到显式调用 start_new_game()。
func load_file() -> Error:
	if !FileAccess.file_exists(SAVE_PATH) :
		if !FileAccess.file_exists(SAVE_BAK_PATH) :
			save_load_error = OK
			_save_write_blocked = false
			return OK
		# 上次替换存档在旧档改名后、新档安装前中断：恢复备份，避免把旧进度当新游戏并让后续保存删除唯一备份。
		var restore_dir : DirAccess = DirAccess.open("user://")
		if restore_dir == null :
			save_load_error = ERR_FILE_CANT_OPEN
			_save_write_blocked = true
			push_warning("恢复备份存档失败：无法打开用户目录。")
			save_load_failed.emit(ERR_FILE_CANT_OPEN)
			return ERR_FILE_CANT_OPEN
		var restore_error : Error = restore_dir.rename(SAVE_BAK_PATH.get_file(), SAVE_PATH.get_file())
		if restore_error != OK :
			save_load_error = restore_error
			_save_write_blocked = true
			push_warning("恢复备份存档失败：%s (%s)" % [error_string(restore_error), SAVE_BAK_PATH])
			save_load_failed.emit(restore_error)
			return restore_error
		push_warning("检测到未完成的存档替换，已从备份恢复原存档。")
	var save_handle : FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if save_handle == null :
		var open_error : Error = FileAccess.get_open_error()
		save_load_error = open_error
		_save_write_blocked = true
		push_warning("读取存档失败：无法打开 %s (%s)" % [SAVE_PATH, error_string(open_error)])
		save_load_failed.emit(open_error)
		return open_error
	if save_handle.get_length() > MAX_SAVE_FILE_BYTES :
		save_handle.close()
		save_load_error = ERR_FILE_CORRUPT
		_save_write_blocked = true
		push_warning("读取存档失败：文件超过大小上限 (%s)" % SAVE_PATH)
		save_load_failed.emit(ERR_FILE_CORRUPT)
		return ERR_FILE_CORRUPT
	save_handle.close()
	var config : ConfigFile = ConfigFile.new()
	var load_error : Error = config.load(SAVE_PATH)
	if load_error == OK and !_is_valid_save_config(config) :
		load_error = ERR_FILE_CORRUPT
	if load_error != OK :
		save_load_error = load_error
		_save_write_blocked = true
		push_warning("读取存档失败：%s (%s)。已阻止覆盖原存档，直到调用 start_new_game() 备份并开启新游戏。" % [error_string(load_error), SAVE_PATH])
		save_load_failed.emit(load_error)
		return load_error
	var save_format_version : int = _get_save_format_version(config)
	# 先重置全部玩家字段与容器，避免缺失字段沿用本进程内存中的旧进度。
	_reset_stats_to_defaults()
	_reset_containers()
	player_name = _read_string(config, "info", "name", player_name)
	player_lv = _read_float(config, "info", "lv", player_lv)
	player_maxhp = _read_float(config, "info", "maxhp", player_maxhp)
	player_hp = _read_float(config, "info", "hp", player_hp)
	player_exp = _read_float(config, "info", "exp", player_exp)
	player_next = _read_float(config, "info", "next", player_next)
	player_gold = _read_float(config, "info", "gold", player_gold)
	player_at = _read_float(config, "info", "at", player_at)
	player_df = _read_float(config, "info", "df", player_df)
	player_time = _read_float(config, "info", "time", player_time)
	player_room = _read_string(config, "info", "room", player_room)
	
	player_previous_name = player_name
	player_previous_lv = player_lv
	player_previous_time = player_time
	player_previous_room = player_room
	
	var had_data_loss : bool = false
	# 按保存的原槽位恢复（允许空洞）；无效 ID 记录数据损失并阻止覆盖原存档。
	for i : int in player_inventory.size() :
		var id : StringName = StringName(_read_string(config, "inventory", str(i), ""))
		if id != &"" :
			var item : BaseItem = ItemDB.new_instance(id)
			if item != null :
				player_inventory[i] = item
			else :
				had_data_loss = true

	# 装备引用优先复用物品栏中同 ID 的同一对象，确保移除库存副本时能同步清除装备；不在物品栏时再按 ID 创建独立实例。
	var armor_id : StringName = StringName(_read_string(config, "info", "armor", ""))
	if armor_id != &"" :
		player_armor = _find_inventory_item_by_id(armor_id)
		if player_armor == null :
			player_armor = ItemDB.new_instance(armor_id)
		if player_armor == null :
			had_data_loss = true
	var weapon_id : StringName = StringName(_read_string(config, "info", "weapon", ""))
	if weapon_id != &"" :
		player_weapon = _find_inventory_item_by_id(weapon_id)
		if player_weapon == null :
			player_weapon = ItemDB.new_instance(weapon_id)
		if player_weapon == null :
			had_data_loss = true

	for i : int in player_box_inventory.size() :
		var id : StringName = StringName(_read_string(config, "box_inventory", str(i), ""))
		if id != &"" :
			var item : BaseItem = ItemDB.new_instance(id)
			if item != null :
				player_box_inventory[i] = item
			else :
				had_data_loss = true
	
	for i : int in player_telephone.size() :
		var id : StringName = StringName(_read_string(config, "telephone", str(i), ""))
		if id != &"" :
			var telephone : BaseTelephone = TelephoneDB.new_instance(id)
			if telephone != null :
				player_telephone[i] = telephone
			else :
				had_data_loss = true
	
	_refresh_capacities()
	if had_data_loss :
		save_load_error = ERR_FILE_CORRUPT
		_save_write_blocked = true
		push_warning("存档包含无法识别的物品/电话 ID，已保留原存档并阻止覆盖；请调用 start_new_game() 备份并开启新游戏。")
		save_load_failed.emit(ERR_FILE_CORRUPT)
		return ERR_FILE_CORRUPT
	_save_format_version = maxi(SAVE_FORMAT_VERSION, save_format_version)
	_preserved_save_entries = _collect_preserved_save_entries(config, save_format_version)
	save_load_error = OK
	_save_write_blocked = false
	return OK

# 发放新游戏初始物品：XR 与示例消耗品“星光糖”。
func _grant_initial_items() -> void:
	add_inventory(ItemDB.new_instance("item:xr"))
	# 示例遭遇战用的初始消耗品。正常流程里也可以改为在大地图拾取/开箱获得。
	add_inventory(ItemDB.new_instance("item:starcandy"))


# Autoload 启动时：只有没有存档的新游戏才发放初始物品，避免每次启动都把
# 初始物品重复塞进已读档的背包。示例额外放一颗“星光糖”，方便直接测试 ITEM。
func _ready() -> void:
	if !FileAccess.file_exists(SAVE_PATH) :
		_grant_initial_items()
	load_file()


# 仅当物品类型为 ARMOR 时设置防具；防御加成由 get_armor_def() 在需要时读取。
func set_armor(item : BaseItem) -> void:
	if is_instance_valid(item) and item._get_type() == BaseItem.ITEMTYPE.ARMOR:
		player_armor = item


# 仅当物品类型为 WEAPON 时设置武器。
func set_weapon(item : BaseItem) -> void:
	if is_instance_valid(item) and item._get_type() == BaseItem.ITEMTYPE.WEAPON:
		player_weapon = item


# 返回当前武器的数值，没有有效武器时返回 0。
func get_weapon_atk() -> float:
	if !is_instance_valid(player_weapon) :
		return 0.0
	return player_weapon._get_value()


# 返回当前防具的数值，没有有效防具时返回 0。
func get_armor_def() -> float:
	if !is_instance_valid(player_armor) :
		return 0.0
	return player_armor._get_value()


# 返回武器显示名，没有有效武器时返回字符串 NONE。
func get_weapon_name() -> String:
	if is_instance_valid(player_weapon) :
		return str(player_weapon._get_display_name())
	return "NONE"


# 返回防具显示名，没有有效防具时返回字符串 NONE。
func get_armor_name() -> String:
	if is_instance_valid(player_armor) :
		return str(player_armor._get_display_name())
	return "NONE"


# 按物品 ID 查找物品栏中第一个有效物品实例，供读档把装备引用绑定到库存副本。
func _find_inventory_item_by_id(item_id : StringName) -> BaseItem:
	for i : int in player_inventory.size() :
		var item : BaseItem = player_inventory[i]
		if is_instance_valid(item) and item._get_id() == item_id :
			return item
	return null


# 物品离开物品栏或被替换时清除对应装备引用，避免出现“物品不在背包却仍生效/仍写回存档”的幽灵装备。
# 仅当装备引用指向被移除的同一个物品实例时才清除，避免误清同 ID 的其他副本。
func _clear_equipment_reference(item : BaseItem) -> void:
	if !is_instance_valid(item) :
		return
	if is_instance_valid(player_armor) and player_armor == item :
		player_armor = null
	if is_instance_valid(player_weapon) and player_weapon == item :
		player_weapon = null


# 按槽位覆盖物品栏中的物品；索引必须落在数组范围内；替换已装备物品时同步清除装备引用。
func set_inventory(ind : int, item : BaseItem) -> void:
	if ind >= 0 and ind < player_inventory.size() :
		var previous : BaseItem = player_inventory[ind]
		if is_instance_valid(previous) and previous != item :
			_clear_equipment_reference(previous)
		player_inventory[ind] = item
		_refresh_capacities()


# 按槽位覆盖电话列表中的对象。
func set_telephone(ind : int, telephone : BaseTelephone) -> void:
	if ind >= 0 and ind < player_telephone.size() :
		player_telephone[ind] = telephone
		_refresh_capacities()


# 扫描物品栏，找到第一个空槽后放入物品；没有空槽时返回 FAILED。
func add_inventory(item : BaseItem) -> Error:
	if is_instance_valid(item) :
		for slot : int in player_inventory.size() :
			if !is_instance_valid(player_inventory[slot]) :
				player_inventory[slot] = item
				_refresh_capacities()
				return OK

	return FAILED


# 按槽位覆盖箱子中的物品。
func set_box_inventory(ind : int, item : BaseItem) -> void:
	if ind >= 0 and ind < player_box_inventory.size() :
		player_box_inventory[ind] = item
		_refresh_capacities()


# 扫描箱子数组，找到第一个空槽后放入物品；没有空槽时返回 FAILED。
func add_box_inventory(item : BaseItem) -> Error:
	if is_instance_valid(item) :
		for slot : int in player_box_inventory.size() :
			if !is_instance_valid(player_box_inventory[slot]) :
				player_box_inventory[slot] = item
				_refresh_capacities()
				return OK

	return FAILED


# 扫描电话列表，找到第一个空槽后放入电话；没有空槽时返回 FAILED。
func add_telephone(telephone : BaseTelephone) -> Error:
	if is_instance_valid(telephone) :
		for slot : int in player_telephone.size() :
			if !is_instance_valid(player_telephone[slot]) :
				player_telephone[slot] = telephone
				_refresh_capacities()
				return OK

	return FAILED


# 移除物品栏指定槽位；槽位无效或为空时不改动容量；若移除的是已装备物品则同步清除装备引用。函数名里的 form 是原代码拼写。
func remove_item_form_inventory(ind : int) -> void:
	if ind >= 0 and ind < player_inventory.size() and is_instance_valid(player_inventory[ind]) :
		var removed : BaseItem = player_inventory[ind]
		_clear_equipment_reference(removed)
		player_inventory.remove_at(ind)
		player_inventory.resize(player_max_inventory_capacity)
		_refresh_capacities()


# 按对象引用从物品栏移除物品（例如当前选中的消耗品），移除成功返回 true。
func remove_inventory_item(item : BaseItem) -> bool:
	if !is_instance_valid(item) :
		return false
	var index : int = player_inventory.find(item)
	if index < 0 :
		return false
	remove_item_form_inventory(index)
	return true


# 移除箱子指定槽位，resize 回最大长度，并重新计算箱子容量计数。
func remove_item_form_box(ind : int) -> void:
	if ind >= 0 and ind < player_box_inventory.size() and is_instance_valid(player_box_inventory[ind]) :
		player_box_inventory.remove_at(ind)
		player_box_inventory.resize(player_max_box_inventory_capacity)
		_refresh_capacities()


# 把物品栏中的物品移到箱子：要求箱子未满，先移除再添加。
func move_item_form_inventory_to_box(ind : int) -> void:
	if ind >= 0 and ind < player_inventory.size() \
		and player_box_inventory_capacity < player_max_box_inventory_capacity :
		var i : BaseItem = player_inventory[ind]
		if is_instance_valid(i) :
			remove_item_form_inventory(ind)
			add_box_inventory(i)


# 把箱子中的物品移到物品栏：要求物品栏未满，先移除再添加。
func move_item_form_box_to_inventory(ind : int) -> void:
	if ind >= 0 and ind < player_box_inventory.size() \
		and player_inventory_capacity < player_max_inventory_capacity :
		var i : BaseItem = player_box_inventory[ind]
		if is_instance_valid(i) :
			remove_item_form_box(ind)
			add_inventory(i)


# 移除电话列表中指定槽位，resize 回最大电话数量并重新计算电话容量计数。
func remove_telephone_form_phone(ind : int) -> void:
	if ind >= 0 and ind < player_telephone.size() and is_instance_valid(player_telephone[ind]) :
		player_telephone.remove_at(ind)
		player_telephone.resize(player_max_telephone_capacity)
		_refresh_capacities()


# 用正则粗略判断 Script.source_code 中某个函数体是否为空（不是完整的 GDScript 语法分析）。
func is_function_empty(script : Script, function_name : String) -> bool:
	var source_code = script.source_code
	var regex = RegEx.new()
	regex.compile("func " + function_name + "\\s*\\([^)]*\\)\\s*:\\s*\\{[^\\w]*\\}")
	var result = regex.search(source_code)
	return result != null


# 全局输入：reload 重新载入当前场景（调试），fullscreen 切换全屏。
# 使用事件判断而不是按帧轮询，避免同一帧多个输入事件导致重复触发。
func _input(event : InputEvent) -> void:
	if event.is_action_pressed("reload") :
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
	elif event.is_action_pressed("fullscreen") :
		get_viewport().set_input_as_handled()
		is_fullscreen = not is_fullscreen
