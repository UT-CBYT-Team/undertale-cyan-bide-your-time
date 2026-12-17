# ============================================================================
# 文件：Scripts/Items/ItemStarCandy.gd
# 作用：示例消耗品“星光糖”。它演示了物品如何：
#       1. 通过 ItemDB 注册（见 item_db.gd）；
#       2. 存在 GameData.player_inventory 里带到战斗中；
#       3. 被使用后在 _used() 里真正修改 GameData.player_hp，并移除自己。
# ============================================================================
class_name ItemStarCandy
extends BaseItem


# 战斗 ITEM 菜单和背包里显示的名字。
func _get_display_name() -> StringName:
	return "星光糖"


# 存档使用的唯一 ID。
func _get_id() -> StringName:
	return "item:starcandy"


# 普通消耗品。
func _get_type() -> ITEMTYPE:
	return ITEMTYPE.NORMAL


# 使用效果：恢复 8 HP（不超过上限），生成两行对话，然后从物品栏移除。
func _used(_slot : int) -> void:
	GameData.player_hp = min(GameData.player_maxhp, GameData.player_hp + 8.0)
	used_text = [
		"[*]你吃下了星光糖。",
		"[*]温暖的甜味散开，\n[align]你恢复了 8 点 HP。",
	]
	GameData.remove_item_form_inventory(_slot)


# 查看说明。
func _info(_slot : int) -> void:
	info_text = [
		"[*]一颗微微发光的糖。\n[align]使用后恢复 8 点 HP。",
	]


# 丢弃：先写文本，再移除。
func _drop(_slot : int) -> void:
	drop_text = [
		"[*]你丢掉了星光糖。",
	]
	GameData.remove_item_form_inventory(_slot)
