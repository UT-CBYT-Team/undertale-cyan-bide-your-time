# ============================================================================
# 文件：Scenes/Objects/Objects/sign.gd
# 作用：第一个告示牌脚本，演示普通对话与带回调的选项对话。
# ============================================================================
#
extends OverworldObject


# 先加入一条普通告示牌文本，再加入“要阅读吗？”选项对话（回调是内联 lambda）；最后启动对话。选“要”时回调会追加一条额外文本。
func _on_player_action() -> void:
	OverworldDialogManager.dialog_add("[*]这是一个告示牌，[wait=0.1]上面有一句话。")
	OverworldDialogManager.dialog_select_add("[*]要阅读吗？", \
		func(select : int):
			if select == 1 :
				OverworldDialogManager.dialog_add("[*]你是baka吗？")\
	,"要", "不要")
	OverworldDialogManager.dialog_start()
