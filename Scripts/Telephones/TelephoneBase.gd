# ============================================================================
# 文件：Scripts/Telephones/TelephoneBase.gd
# 作用：电话基类（class_name：BaseTelephone，@abstract，RefCounted）。
# 读码提示：当前工程只有这个抽象基类，TelephoneDB 也没有注册具体电话实现；子类需要实现显示名、ID，并可重写 _used() 填充 used_text。
# ============================================================================
#
@abstract
class_name BaseTelephone extends RefCounted


# 使用电话产生的对话文本：由 call_panel 在调用 _used() 后读取。
var used_text : Array[String] = []


# 抽象方法：返回电话显示名。
@abstract
func _get_display_name() -> StringName


# 抽象方法：返回电话数据库 ID。
@abstract
func _get_id() -> StringName


# 使用电话的默认实现：空操作；子类可在此写入 used_text。
func _used(_slot : int) -> void:
	pass
