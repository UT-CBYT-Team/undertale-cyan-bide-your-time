# ============================================================================
# 文件：Scenes/Battle/Dialog/battle_dialog.gd
# 作用：战斗内玩家侧对话框（Node2D 版本）。
# 读码提示：与探索对话框类似，但只保存纯字符串队列，每次取队首交给 TextTyper；结束后发出 dialog_finished。
# ============================================================================
#
extends Node2D


signal dialog_finished


@export var typer : TextTyper


var dialog_list : Array[String] = []
var started : bool = false


# 已启动且打字机完成时，confirm 会进入下一条或结束对话。
func _process(_delta: float) -> void:
	if started :
		if typer.is_typer_finished() :
			if Input.is_action_just_pressed("confirm") :
				if dialog_list.is_empty() :
					dialog_end()
				else:
					_goto_next()


# 把一条文本追加到对话队列尾部。
func dialog_add(msg : String) -> void:
	dialog_list.append(msg)


# 把 BattleData 按钮状态设为 Dialog，显示面板并开始播放第一条。
func dialog_start() -> void:
	BattleData.set_button_state("Dialog")
	visible = true
	started = true
	_goto_next()


# 隐藏面板，等待 0.025 秒后清除启动标记并发出 dialog_finished。
func dialog_end() -> void:
	visible = false
	await get_tree().create_timer(0.025).timeout
	started = false
	dialog_finished.emit()


# 从队首 pop_front 一条文本并交给 typer.restart()。
func _goto_next() -> void:
	var _next_msg : String = dialog_list.pop_front()
	typer.restart(_next_msg)
