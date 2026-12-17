# ============================================================================
# 文件：Scenes/Objects/Objects/sign_2.gd
# 作用：第二个告示牌脚本，演示自定义打字机标签（align、@）。
# 读码提示：文本中的 [align] 会被 TextTyper 转成两个空格缩进，[@] 会转成一个空格。
# ============================================================================
#
extends OverworldObject


# 连续加入四条中/英/日三语文本，然后启动对话队列。
func _on_player_action() -> void:
	OverworldDialogManager.dialog_add(\
		"[*]我喜欢你！我喜欢你！我喜欢你！"+\
		"\n[align]我喜欢你！我喜欢你！我喜欢你！"+\
		"\n[align]我喜欢你！我喜欢你！我喜欢你！"
	)
	OverworldDialogManager.dialog_add(\
		"[*]I[@]like[@]you!I[@]like[@]you!"+\
		"\n[align]I[@]like[@]you!I[@]like[@]you!"+\
		"\n[align]I[@]like[@]you!I[@]like[@]you!"
	)
	OverworldDialogManager.dialog_add(\
		"[*]あなたのことが好きです！"+\
		"\n[align]あなたのことが好きです！"+\
		"\n[align]あなたのことが好きです！"
	)
	OverworldDialogManager.dialog_add(\
		"[*]我喜欢你！我喜欢你！我喜欢你！"+\
		"\n[*]I[@]like[@]you!I[@]like[@]you!"+\
		"\n[*]あなたのことが好きです！"
	)
	OverworldDialogManager.dialog_start()
