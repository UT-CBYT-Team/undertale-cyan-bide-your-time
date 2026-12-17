# ============================================================================
# 文件：AutoLoad/TelephoneDataBase/telephone_db.gd
# 作用：电话对象注册表（Autoload：TelephoneDB）。
# 读码提示：结构与 ItemDB 类似，但 _db 的值类型是 BaseTelephone；原代码 _init 没有注册任何电话。
# 读码提示：原代码 register_item() 中的类型检查写的是 BaseItem，而这里存的是 BaseTelephone；阅读时留意这一差异，本次未改动。
# ============================================================================
#
extends Node


var _db : Dictionary[StringName, BaseTelephone] = {}


# 原实现为空，目前没有预注册电话。
func _init() -> void:
	pass


# 实例化传入脚本并以对象 ID 存入 _db；原代码检查 obj is BaseItem，且成功时返回 OK，失败返回 FAILED。
func register_item(item : Script) -> Error:
	var obj : Object = item.new()
	
	if obj is BaseItem :
		_db[obj._get_id()] = obj
		return OK
		
	return FAILED


# 按 ID 返回电话显示名，找不到时返回空字符串。
func get_display_name(id : StringName) -> String:
	if _db.has(id) :
		return _db[id]._get_display_name()
		
	return ""


# 按 ID 从已注册脚本创建新实例；找不到时返回 null。
func new_instance(id : StringName) -> BaseTelephone:
	if _db.has(id) :
		return _db[id].get_script().new()
	
	return null
		
