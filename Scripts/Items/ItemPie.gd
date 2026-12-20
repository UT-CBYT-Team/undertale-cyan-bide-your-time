# ============================================================================
# 文件：Scripts/Items/ItemPie.gd
# 作用：物品“奶油糖肉桂派”（class_name：ItemPie，继承 BaseItem）。
# 读码提示：使用效果恢复 99 HP 并生成文本；是否移除由使用入口统一处理。
# ============================================================================
#
class_name ItemPie extends BaseItem


# 返回显示名“奶油糖肉桂派”。
func _get_display_name() -> StringName:
	return "奶油糖肉桂派"


# 返回数据库 ID item:pie。
func _get_id() -> StringName:
	return "item:pie"


# 返回 NORMAL。
func _get_type() -> ITEMTYPE:
	return ITEMTYPE.NORMAL


# 恢复 99 HP（不超过上限）并生成三条使用文本；是否移除由使用入口统一处理。
func _used(_slot : int) -> void:
	GameData.player_hp = minf(GameData.player_maxhp, GameData.player_hp + 99.0)
	used_text = [
		"[*]你使用了奶油糖肉桂派。",
		"[*]你恢复了99点HP。",
		"[*]这个物品位于物品栏的第" + str(_slot) + "槽位。",
	]


# 生成三条查看说明文本（含自定义 [wait] / [align] 标签）。
func _info(_slot : int) -> void:
	info_text = [
		"[*]充满爱心的奶油糖肉桂派，[wait=0.1]可以\n[align]恢复99点HP。",
		"[*]可以恢复99点HP。",
		"[*]这是托丽尔亲手做的。",
	]


# 丢弃：写文本；是否移除由使用入口统一处理。
func _drop(_slot : int) -> void:
	drop_text = [
		"[*]你丢掉了奶油糖肉桂派。",
	]
