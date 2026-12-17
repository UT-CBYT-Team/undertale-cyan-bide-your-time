# ============================================================================
# 文件：Scenes/Battle/UI/battle_ui.gd
# 作用：战斗 HUD：显示玩家名字、等级与 HP 条。
# 读码提示：HP 条宽度按 1.25 像素/点换算；HP 文本的横坐标根据最大 HP 计算。
# ============================================================================
#
extends Node2D


@export var info_label : Label
@export var hp_bottom_panel : Panel
@export var hp_top_panel : Panel
@export var hp_label : Label


# 每帧刷新名字/等级文本、HP 底条与顶条宽度，以及 HP 数字文本和位置。
func _process(delta: float) -> void:
	info_label.text = GameData.player_name + "   lv " + str(int(GameData.player_lv))
	hp_bottom_panel.size.x = GameData.player_maxhp * 1.25
	hp_top_panel.size.x = GameData.player_hp * 1.25
	hp_label.text = str(int(GameData.player_hp)) + " / " + str(int(GameData.player_maxhp))
	hp_label.position.x = 289.0 + GameData.player_maxhp * 1.25
