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
	BattleData.set_button_state("EnemyDialog")
	visible = true
	started = true
	_goto_next()


# 隐藏面板，等待 0.025 秒后清除标记并发出 dialog_finished。
func dialog_end() -> void:
	visible = false
	await get_tree().create_timer(0.025).timeout
	started = false
	dialog_finished.emit()


# 取出队首文本并交给 typer.restart()。
func _goto_next() -> void:
	var _next_msg : String = dialog_list.pop_front()
	typer.restart(_next_msg)
	

# 直接设置 control 节点的位置（用于外部微调打字机区域）。
func set_typer_position(pos : Vector2) -> void:
	control.position = pos
