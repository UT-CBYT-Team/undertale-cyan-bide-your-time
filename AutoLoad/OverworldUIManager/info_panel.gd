# ============================================================================
# 文件：AutoLoad/OverworldUIManager/info_panel.gd
# 作用：探索菜单常驻的玩家简要信息面板。
# ============================================================================
#
extends OverworldUIPanel


@export var name_label: Label
@export var lv_label: Label
@export var hp_label: Label
@export var gold_label: Label


# 用 GameData 中的玩家名字、等级、HP 和金币刷新四行 Label。
func ui_show():
	name_label.text = GameData.player_name
	lv_label.text = "lv  " + str(int(GameData.player_lv))
	hp_label.text = "hp  " + str(int(GameData.player_hp)) + "/" + str(int(GameData.player_maxhp))
	gold_label.text = "g  " + str(int(GameData.player_gold))
	


# 抽象基类要求的隐藏方法；原实现为空，面板内容保持不变。
func ui_hide():
	pass
