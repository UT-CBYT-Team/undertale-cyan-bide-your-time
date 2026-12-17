# ============================================================================
# 文件：Scripts/Items/ItemStick.gd
# 作用：物品“木棍”（class_name：ItemStick，继承 BaseItem）。
# 读码提示：标记为 WEAPON，但没有重写 _get_value()，因此基础攻击加成为 0.0。
# ============================================================================
#
class_name ItemStick extends BaseItem


# 返回显示名“木棍”。
func _get_display_name() -> StringName:
	return "木棍"


# 返回数据库 ID item:stick。
func _get_id() -> StringName:
	return "item:stick"


# 返回 WEAPON，因而可以被 set_weapon() 装备。
func _get_type() -> ITEMTYPE:
	return ITEMTYPE.WEAPON
