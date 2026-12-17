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
var player_hp : float = 20.0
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


# 全屏属性：setter 直接调用 DisplayServer.window_set_mode，值 3 为全屏、0 为窗口。
var is_fullscreen : bool = false:
	set(value):
		if value :
			DisplayServer.window_set_mode(3)
		else:
			DisplayServer.window_set_mode(0)
		is_fullscreen = value


# 初始化固定长度的物品栏和箱子数组，空槽保持为 null。
func _init() -> void:
	player_inventory.resize(player_max_inventory_capacity)
	player_box_inventory.resize(player_max_box_inventory_capacity)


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


# 读取 INI 并恢复玩家数据。没有存档时 get_value 会返回默认值；装备和物品按保存的 ID 经数据库重建，ID 为空时 new_instance 返回 null。
func load_file() -> void:
	var config : ConfigFile = ConfigFile.new()
	config.load(SAVE_PATH)
	player_name = config.get_value("info", "name", player_name)
	player_lv = config.get_value("info", "lv", player_lv)
	player_maxhp = config.get_value("info", "maxhp", player_maxhp)
	player_hp = config.get_value("info", "hp", player_hp)
	player_exp = config.get_value("info", "exp", player_exp)
	player_next = config.get_value("info", "next", player_next)
	player_gold = config.get_value("info", "gold", player_gold)
	player_at = config.get_value("info", "at", player_at)
	player_df = config.get_value("info", "df", player_df)
	player_time = config.get_value("info", "time", player_time)
	player_room = config.get_value("info", "room", player_room)
	
	player_previous_name = player_name
	player_previous_lv = player_lv
	player_previous_time = player_time
	player_previous_room = player_room
	
	var armor_id : StringName = config.get_value("info", "armor", "")
	player_armor = ItemDB.new_instance(armor_id)
	
	var weapon_id : StringName = config.get_value("info", "weapon", "")
	player_weapon = ItemDB.new_instance(weapon_id)
	
	for i : int in player_inventory.size() :
		var id : StringName = config.get_value("inventory", str(i), "")
		add_inventory(ItemDB.new_instance(id))
	
	for i : int in player_box_inventory.size() :
		var id : StringName = config.get_value("box_inventory", str(i), "")
		add_box_inventory(ItemDB.new_instance(id))
	
	for i : int in player_telephone.size() :
		var id : StringName = config.get_value("telephone", str(i), "")
		add_telephone(TelephoneDB.new_instance(id))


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
	if item._get_type() == BaseItem.ITEMTYPE.ARMOR:
		player_armor = item


# 仅当物品类型为 WEAPON 时设置武器。
func set_weapon(item : BaseItem) -> void:
	if item._get_type() == BaseItem.ITEMTYPE.WEAPON:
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
		return player_weapon._get_display_name()
	return "NONE"


# 返回防具显示名，没有有效防具时返回字符串 NONE。
func get_armor_name() -> String:
	if is_instance_valid(player_armor) :
		return player_armor._get_display_name()
	return "NONE"


# 按槽位覆盖物品栏中的物品。原判断使用 ind <= size()，边界允许等于长度，这里只加注释、保留原逻辑。
func set_inventory(ind : int, item : BaseItem) -> void:
	if ind >= 0 and ind <= player_inventory.size() :
		player_inventory[ind] = item


# 按槽位覆盖电话列表中的对象，同样保留原代码的 ind <= size() 边界判断。
func set_telephone(ind : int, telephone : BaseTelephone) -> void:
	if ind >= 0 and ind <= player_telephone.size() :
		player_telephone[ind] = telephone


# 扫描物品栏，找到第一个空槽后放入物品并增加已用容量计数；没有空槽时返回 FAILED。
func add_inventory(item : BaseItem) -> Error:
	if is_instance_valid(item) :
		for slot : int in player_inventory.size() :
			var i : BaseItem = player_inventory[slot]
			
			if !is_instance_valid(i) :
				player_inventory[slot] = item
				player_inventory_capacity += 1
				return OK
	
	return FAILED


# 按槽位覆盖箱子中的物品。
func set_box_inventory(ind : int, item : BaseItem) -> void:
	if ind >= 0 and ind <= player_box_inventory.size() :
		player_box_inventory[ind] = item


# 扫描箱子数组，找到第一个空槽后放入物品并增加容量计数；没有空槽时返回 FAILED。
func add_box_inventory(item : BaseItem) -> Error:
	if is_instance_valid(item) :
		for slot : int in player_box_inventory.size() :
			var i : BaseItem = player_box_inventory[slot]
			
			if !is_instance_valid(i) :
				player_box_inventory[slot] = item
				player_box_inventory_capacity += 1
				return OK
	
	return FAILED


# 扫描电话列表，找到第一个空槽后放入电话并增加电话容量计数；没有空槽时返回 FAILED。
func add_telephone(telephone : BaseTelephone) -> Error:
	if is_instance_valid(telephone) :
		for slot : int in player_telephone.size() :
			var i : BaseTelephone = player_telephone[slot]
			
			if !is_instance_valid(i) :
				player_telephone[slot] = telephone
				player_telephone_capacity += 1
				return OK
	
	return FAILED


# 移除物品栏指定槽位，resize 回最大长度以保留空槽，并减少已用容量。函数名里的 form 是原代码拼写。
func remove_item_form_inventory(ind : int) -> void:
	if ind >= 0 and ind <= player_inventory.size() :
		player_inventory.remove_at(ind)
		player_inventory.resize(player_max_inventory_capacity)
		player_inventory_capacity -= 1


# 移除箱子指定槽位，resize 回最大长度，并减少箱子容量计数。
func remove_item_form_box(ind : int) -> void:
	if ind >= 0 and ind <= player_box_inventory.size() :
		player_box_inventory.remove_at(ind)
		player_box_inventory.resize(player_max_box_inventory_capacity)
		player_box_inventory_capacity -= 1


# 把物品栏中的物品移到箱子：要求箱子容量小于 10，先移除再添加。
func move_item_form_inventory_to_box(ind : int) -> void:
	if ind >= 0 and ind <= player_inventory.size() and player_box_inventory_capacity < 10 :
		var i : BaseItem = player_inventory[ind]
		if is_instance_valid(i) :
			remove_item_form_inventory(ind)
			add_box_inventory(i)


# 把箱子中的物品移到物品栏：要求物品栏容量小于 8，先移除再添加。
func move_item_form_box_to_inventory(ind : int) -> void:
	if ind >= 0 and ind <= player_box_inventory.size() and player_inventory_capacity < 8 :
		var i : BaseItem = player_box_inventory[ind]
		if is_instance_valid(i) :
			remove_item_form_box(ind)
			add_inventory(i)


# 移除电话列表中指定槽位，resize 回最大电话数量并减少电话容量计数。
func remove_telephone_form_phone(ind : int) -> void:
	if ind >= 0 and ind <= player_telephone.size() :
		player_telephone.remove_at(ind)
		player_telephone.resize(player_max_telephone_capacity)
		player_telephone_capacity -= 1


# 用正则粗略判断 Script.source_code 中某个函数体是否为空（不是完整的 GDScript 语法分析）。
func is_function_empty(script : Script, function_name : String) -> bool:
	var source_code = script.source_code
	var regex = RegEx.new()
	regex.compile("func " + function_name + "\\s*\\([^)]*\\)\\s*:\\s*\\{[^\\w]*\\}")
	var result = regex.search(source_code)
	return result != null


# 全局输入：reload 载入场景，fullscreen 切换全屏。原代码 reload 分支同时调用 reload_current_scene() 和 change_scene_to_file(主场景)，两种行为都保留。
func _input(event):
	if Input.is_action_just_pressed("reload"):
		get_tree().reload_current_scene()
		var main_scene_path : String = \
			ProjectSettings.get_setting("application/run/main_scene")
		get_tree().change_scene_to_file(main_scene_path)
	if Input.is_action_just_pressed("fullscreen"):
		is_fullscreen = not is_fullscreen
