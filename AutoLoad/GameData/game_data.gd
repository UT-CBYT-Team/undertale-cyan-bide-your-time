# ============================================================================
# 文件：AutoLoad/GameData/game_data.gd
# 作用：全局玩家档案与存档读写（Autoload：GameData）。
# 读码提示：玩家数值、装备、物品、电话都集中在这个单例中。
# 读码提示：存档使用 ConfigFile 写到 user://save.ini；装备与物品只保存 ID，读档时经 ItemDB / TelephoneDB 重新创建实例。
# ============================================================================
#
extends Node


# 存档路径：user:// 由 Godot 映射到用户数据目录。
const SAVE_PATH : String = "user://save.ini"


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


# 每帧累加游玩时间（秒），供存档界面显示。
func _process(delta : float) -> void:
	player_time += delta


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


# 按当前数组中有效对象的数量重算已用容量计数。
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


# 把当前数值、装备 ID、物品 ID、电话 ID 写入 INI，同时记录 previous_* 字段，供存档界面显示“上次存档”的信息。
func save_file() -> void:
	var config : ConfigFile = ConfigFile.new()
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

	player_previous_name = player_name
	player_previous_lv = player_lv
	player_previous_time = player_time
	player_previous_room = player_room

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

	config.save(SAVE_PATH)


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


# 读取 INI 并恢复玩家数据。没有存档或存档损坏时直接返回并保持当前状态；
# 有效存档会先清空旧容器再按保存的槽位重建，避免读档变成“追加合并”。
func load_file() -> void:
	var config : ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK :
		return
	_reset_containers()
	player_name = _read_string(config, "info", "name", player_name)
	player_lv = _read_float(config, "info", "lv", player_lv)
	player_maxhp = maxf(1.0, _read_float(config, "info", "maxhp", player_maxhp))
	player_hp = clampf(_read_float(config, "info", "hp", player_hp), 0.0, player_maxhp)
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

	var armor_id : StringName = StringName(_read_string(config, "info", "armor", ""))
	player_armor = ItemDB.new_instance(armor_id)

	var weapon_id : StringName = StringName(_read_string(config, "info", "weapon", ""))
	player_weapon = ItemDB.new_instance(weapon_id)

	# 按保存的槽位顺序重建并压缩到连续槽位；无效 ID 跳过，避免留下空洞导致容量计数与 UI 索引空间不一致。
	for i : int in player_inventory.size() :
		var id : StringName = StringName(_read_string(config, "inventory", str(i), ""))
		if id != &"" :
			var item : BaseItem = ItemDB.new_instance(id)
			if item != null :
				add_inventory(item)
	
	for i : int in player_box_inventory.size() :
		var id : StringName = StringName(_read_string(config, "box_inventory", str(i), ""))
		if id != &"" :
			var item : BaseItem = ItemDB.new_instance(id)
			if item != null :
				add_box_inventory(item)
	
	for i : int in player_telephone.size() :
		var id : StringName = StringName(_read_string(config, "telephone", str(i), ""))
		if id != &"" :
			var telephone : BaseTelephone = TelephoneDB.new_instance(id)
			if telephone != null :
				add_telephone(telephone)

	_refresh_capacities()


# Autoload 启动时：只有没有存档的新游戏才发放初始物品，避免每次启动都把
# 初始物品重复塞进已读档的背包。示例额外放一颗“星光糖”，方便直接测试 ITEM。
func _ready() -> void:
	if !FileAccess.file_exists(SAVE_PATH) :
		add_inventory(ItemDB.new_instance("item:xr"))
		# 示例遭遇战用的初始消耗品。正常流程里也可以改为在大地图拾取/开箱获得。
		add_inventory(ItemDB.new_instance("item:starcandy"))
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


# 按槽位覆盖物品栏中的物品；索引必须落在数组范围内。
func set_inventory(ind : int, item : BaseItem) -> void:
	if ind >= 0 and ind < player_inventory.size() :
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


# 移除物品栏指定槽位；槽位无效或为空时不改动容量。函数名里的 form 是原代码拼写。
func remove_item_form_inventory(ind : int) -> void:
	if ind >= 0 and ind < player_inventory.size() and is_instance_valid(player_inventory[ind]) :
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
