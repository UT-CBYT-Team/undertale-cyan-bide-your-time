# ============================================================================
# 文件：Scripts/Items/ItemBandage.gd
# 作用：物品“绷带”（class_name：ItemBandage，继承 BaseItem）。
# 读码提示：原脚本没有重写使用/查看/丢弃方法，因此沿用基类的空实现；它被标记为 ARMOR 类型。
# ============================================================================
#
class_name ItemBandage extends BaseItem


# 返回显示名“绷带”。
func _get_display_name() -> StringName:
	return "绷带"


# 返回数据库 ID item:bandage。
func _get_id() -> StringName:
	return "item:bandage"


# 返回 ARMOR，因而可以被 set_armor() 装备。
func _get_type() -> ITEMTYPE:
	return ITEMTYPE.ARMOR
