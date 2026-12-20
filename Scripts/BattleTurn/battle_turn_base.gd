# ============================================================================
# 文件：Scripts/BattleTurn/battle_turn_base.gd
# 作用：敌人回合脚本抽象基类（class_name：BattleTurnBase，@abstract）。
# 读码提示：具体回合继承它并实现 turn_dialog / turn_start / turn_process；辅助方法通过 BattleArena 组查找并操作竞技场。
# ============================================================================
#
@abstract
class_name BattleTurnBase extends Node2D


# 回合内部帧计数器，供具体回合脚本使用。
var timer : int = 0


# 抽象钩子：进入敌人对话阶段时由 battle_menu_info 调用一次。
@abstract
func turn_dialog()


# 抽象钩子：进入 EnemyTurn 时由 battle_menu_info 调用一次。
@abstract
func turn_start()


# 抽象钩子：EnemyTurn 期间每帧调用。
@abstract
func turn_process(_delta)


# 把 BattleData 按钮状态设为 EnemyTurn，从而进入敌人行动阶段。
func start() -> void:
	BattleData.set_button_state("EnemyTurn")


# 结束当前回合：找到 Battle 组节点并把 turn_index 在 turns 数组内循环递增，设置按钮状态（默认 Button）；不释放自身以便回合节点复用。
func end_turn(state : String = "Button") -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	if battle[0].turns.is_empty() :
		BattleData.set_button_state(state)
		return
	battle[0].turn_index = (battle[0].turn_index + 1) % battle[0].turns.size()
	BattleData.set_button_state(state)
	


# 通过 BattleArena 组调用竞技场的 arena_resize()；找不到竞技场时直接返回。
func arena_resize(_up : float, _down : float, _left : float, _right : float, speed = null) -> void:
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if arena.is_empty() :
		return
	arena[0].arena_resize(_up, _down, _left, _right, speed)


# 通过 BattleArena 组调用竞技场的 arena_move_to()；x/y 省略时保持竞技场当前坐标，找不到竞技场时直接返回。
func arena_move_to(x = null, y = null, speed = 0.5) -> void:
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if arena.is_empty() :
		return
	var target_x : float = arena[0].position.x if x == null else float(x)
	var target_y : float = arena[0].position.y if y == null else float(y)
	arena[0].arena_move_to(target_x, target_y, speed)


# 设置竞技场旋转角度（通过组查找）。
func set_arena_angle(angle : float = 0.0) -> void :
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if arena.is_empty() :
		return
	arena[0].rotation_degrees = angle


# 直接设置竞技场位置（通过组查找）。
func set_arena_position(pos : Vector2 = Vector2(320, 320)) -> void :
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if arena.is_empty() :
		return
	arena[0].position = pos


# 返回竞技场旋转角度；找不到竞技场时返回 0。
func get_arena_angle() -> float :
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if arena.is_empty() :
		return 0.0
	return arena[0].rotation_degrees


# 返回竞技场位置；找不到竞技场时返回 Vector2.ZERO。
func get_arena_position() -> Vector2 :
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if arena.is_empty() :
		return Vector2.ZERO
	return arena[0].position
