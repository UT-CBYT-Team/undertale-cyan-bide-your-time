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
# 对话代次：用于丢弃上一次结束等待期间到达的过期回调，避免重复发出 dialog_finished。
var _dialog_token : int = 0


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
	_dialog_token += 1
	BattleData.set_button_state("Dialog")
	visible = true
	started = true
	if dialog_list.is_empty() :
		dialog_end()
		return
	_goto_next()


# 立即隐藏面板、标记已结束，等待 0.025 秒后发出 dialog_finished；重复调用和期间重新开始的对话不会重复发出信号。
func dialog_end() -> void:
	if !started and !visible :
		return
	started = false
	visible = false
	var token : int = _dialog_token
	await get_tree().create_timer(0.025).timeout
	if !is_inside_tree() or token != _dialog_token :
		return
	dialog_finished.emit()


# 从队首 pop_front 一条文本并交给 typer.restart()。
func _goto_next() -> void:
	if dialog_list.is_empty() :
		dialog_end()
		return
	var _next_msg : String = dialog_list.pop_front()
	typer.restart(_next_msg)
