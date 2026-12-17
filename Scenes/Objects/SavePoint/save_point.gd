# ============================================================================
# 文件：Scenes/Objects/SavePoint/save_point.gd
# 作用：存档点脚本，继承 OverworldObject。
# ============================================================================
#
extends OverworldObject


# 导出房间名，用于保存界面显示和存档记录。
@export var room_name : String


# 把当前房间名写入 GameData.player_room，并打开存档 UI；ui_show 中会先恢复满 HP。
func _on_player_action():
	GameData.player_room = room_name
	OverworldUIManager.show_save_ui()
