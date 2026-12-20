# ============================================================================
# 文件：Scenes/Battle/EnemyDialog/battle_enemy_dialog.gd
# 作用：战斗内敌人侧对话框。
# 读码提示：启动时把 BattleData 按钮状态设为 EnemyDialog（从而使行动方变为 Enemy），并通过 wide_dir 控制对话气泡宽度与文字位置。
# ============================================================================
#
extends Node2D


signal dialog_finished


@export var control : Control
@export var typer : TextTyper
@export var wide_sprite : AnimatedSprite2D
# wide_dir 属性：setter 同时设置气泡动画帧，并按 0/1 把打字机挪到 (36,6) 或 (12,6)。
@export var wide_dir : int = 0 :
	set(value):
		wide_sprite.frame = value
		wide_dir = value
		match value :
			0:
				typer.position = Vector2(36.0, 6.0)
			1:
				typer.position = Vector2(12.0, 6.0)


var dialog_list : Array[String] = []
var started : bool = false
# 对话代次：用于丢弃上一次结束等待期间到达的过期回调。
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


# 向队尾追加一条敌人对话文本。
func dialog_add(msg : String) -> void:
	dialog_list.append(msg)


# 设置状态为 EnemyDialog，显示面板并播放第一条文本。
func dialog_start() -> void:
	_dialog_token += 1
	BattleData.set_button_state("EnemyDialog")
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


# 取出队首文本并交给 typer.restart()。
func _goto_next() -> void:
	if dialog_list.is_empty() :
		dialog_end()
		return
	var _next_msg : String = dialog_list.pop_front()
	typer.restart(_next_msg)


# 直接设置 control 节点的位置（用于外部微调打字机区域）。
func set_typer_position(pos : Vector2) -> void:
	control.position = pos
