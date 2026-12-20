# ============================================================================
# 文件：Scripts/Items/ItemXR.gd
# 作用：物品“XR”（class_name：ItemXR，继承 BaseItem），既是初始物品也是测试用消耗品。
# 读码提示：使用/查看/丢弃文本带有 [speed=0.01] 等自定义标签；使用与丢弃由入口根据文本统一移除，物品本身没有实际恢复 HP 或产生其他数值效果。
# ============================================================================
#
class_name ItemXR extends BaseItem

# 返回显示名 XR。
func _get_display_name() -> StringName:
	return "XR"


# 返回数据库 ID item:xr。
func _get_id() -> StringName:
	return "item:xr"


# 返回 NORMAL。
func _get_type() -> ITEMTYPE:
	return ITEMTYPE.NORMAL


# 生成一条使用文本；是否移除由使用入口统一处理。
func _used(_slot : int) -> void:
	used_text = [
		"[speed=0.01][*]You[@]ate[@]XR.",
	]


# 生成一条查看文本。
func _info(_slot : int) -> void:
	info_text = [
		"[speed=0.01][*]This[@]is[@]XR.",
	]


# 生成丢弃文本；是否移除由使用入口统一处理。
func _drop(_slot : int) -> void:
	drop_text = [
		"[speed=0.01][*]You[@]discarded[@]XR.",
	]
