# ============================================================================
# 文件：AutoLoad/ItemDataBase/item_db.gd
# 作用：物品脚本注册表（Autoload：ItemDB）。
# 读码提示：数据库保存的是“物品脚本的原型实例”，取值时按脚本再 new 出一个新实例。
# 读码提示：_init 只注册了绷带、木棍、派和 XR 四种物品。
# ============================================================================
#
extends Node


var _db : Dictionary[StringName, BaseItem] = {}


# 注册四种内置物品脚本。
func _init() -> void:
	register_item(ItemBandage)
	register_item(ItemStick)
	register_item(ItemPie)
	register_item(ItemXR)
	# 示例遭遇战用的消耗品：使用后恢复 8 HP。
	register_item(ItemStarCandy)
	register_item(ItemMonsterCandy)


# 实例化物品脚本并检查它是否是 BaseItem，然后以物品 ID 作为键存入 _db；检查失败返回 FAILED。
func register_item(item : Script) -> Error:
	var obj : Object = item.new()
	
	if obj is BaseItem :
		_db[obj._get_id()] = obj
		return OK
		
	return FAILED


# 按 ID 返回已注册物品的显示名，找不到时返回空字符串。
func get_display_name(id : StringName) -> String:
	if _db.has(id) :
		return _db[id]._get_display_name()
		
	return ""


# 按 ID 取出对应脚本并创建一份新实例；找不到时返回 null。
func new_instance(id : StringName) -> BaseItem:
	if _db.has(id) :
		return _db[id].get_script().new()
	
	return null
		
