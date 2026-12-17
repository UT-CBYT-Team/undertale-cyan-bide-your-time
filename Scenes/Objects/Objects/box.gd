# ============================================================================
# 文件：Scenes/Objects/Objects/box.gd
# 作用：可交互箱子脚本，继承 OverworldObject。
# ============================================================================
#
extends OverworldObject


# 弹出“打开箱子吗？”二选一对话框，回调为 open_select。
func _on_player_action() -> void:
	OverworldDialogManager.dialog_select_add("[*]打开箱子吗？",open_select, "要", "不要")
	OverworldDialogManager.dialog_start()


# 选择第 1 项（要）时打开箱子/储物箱 UI；选第 2 项（不要）时不做任何事。
func open_select(select) -> void :
	if select == 1 :
		OverworldUIManager.show_box_ui()
