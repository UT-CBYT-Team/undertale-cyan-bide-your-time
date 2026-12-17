# ============================================================================
# 文件：Scenes/Battle/Turns/LumiTurn/lumi_turn.gd
# 作用：LUMI 的敌人回合脚本，继承 BattleTurn。
# 说明：一个场景实例负责一种弹幕（pattern），遭遇战里放两个实例轮流使用。
# 读码提示：没有调用基类的 end_turn()，而是重写它来让 turn_index 在两个回合间循环；
#          基类 end_turn 会 queue_free() 自己，而示例希望回合节点可以反复复用。
# ============================================================================
class_name LumiTurn
extends BattleTurn


# 0 = 星雨（上方下落）；1 = 两侧星矢（左右横穿）。
@export_enum("Star Rain", "Side Stars") var pattern_id : int = 0
# 这个回合持续多久后自动结束；数值要留够最后一波弹幕飞过竞技场的时间。
@export var duration : float = 3.8
# 两波弹幕之间的间隔（秒）。
@export var wave_interval : float = 0.36
# 一共发几波。
@export var wave_count : int = 7
# 子弹速度（像素/秒）。
@export var bullet_speed : float = 145.0
# 每颗子弹造成的伤害；会写进 bullet.hb.color，由红色灵魂的 on_hit() 读取。
@export var bullet_damage : int = 4

const BULLET_SCENE : PackedScene = preload("res://Scenes/Battle/Bullets/LumiBullet/lumi_bullet.tscn")

var _battle = null
var _soul : BattlePlayerSoul = null
var _arena : BattleArena = null
var _elapsed : float = 0.0
var _next_wave_time : float = 0.0
var _waves_fired : int = 0
var _ending : bool = false


# 从 Battle 组取当前战斗；返回的是动态对象，方便调用示例遭遇战自己的方法。
func _get_battle():
	var battles : Array = get_tree().get_nodes_in_group("Battle")
	if battles.is_empty() :
		return null
	return battles[0]


# EnemyDialog 阶段：把敌人台词放进气泡并开始播放。对话结束后由遭遇战的
# _on_battle_enemy_dialog_dialog_finished() 把状态切到 EnemyTurn。
func turn_dialog() -> void:
	var battle = _get_battle()
	if battle == null :
		return
	var enemy_dialog = battle.enemy_dialog
	var enemy : BattleEnemy = battle.enemies[0]
	enemy_dialog.wide_dir = 0 if pattern_id == 0 else 1
	if enemy.can_spare :
		enemy_dialog.dialog_add(\
			"[speed=0.015]* LUMI 望着你，\n星光一明一灭。")
	elif pattern_id == 0 :
		enemy_dialog.dialog_add(\
			"[speed=0.015]* LUMI 忽明忽暗，\n像快熄灭的星。")
	else :
		enemy_dialog.dialog_add(\
			"[speed=0.015]* LUMI 转了个圈，\n撒下一片星屑。")
	enemy_dialog.dialog_start()


# EnemyTurn 阶段开始时由 BattleMenu.turn_process() 调用一次：重置本回合所有状态。
func turn_start() -> void:
	_battle = _get_battle()
	_elapsed = 0.0
	_next_wave_time = 0.2
	_waves_fired = 0
	_ending = false
	_soul = null
	_arena = null
	var souls : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if !souls.is_empty() :
		_soul = souls[0]
	var arenas : Array = get_tree().get_nodes_in_group("BattleArena")
	if !arenas.is_empty() :
		_arena = arenas[0]
	_clear_bullets()


# EnemyTurn 阶段每帧由 BattleMenu.turn_process() 调用。
func turn_process(delta : float) -> void:
	if _ending or _battle == null or _soul == null or _arena == null :
		return
	# 玩家死亡时立刻停止弹幕并通知遭遇战；不能让敌人继续无限攻击。
	if GameData.player_hp <= 0.0 :
		_ending = true
		_clear_bullets()
		_battle.on_player_defeated()
		return
	_elapsed += delta
	while _waves_fired < wave_count and _elapsed >= _next_wave_time :
		_spawn_wave(_waves_fired)
		_waves_fired += 1
		_next_wave_time += wave_interval
	if _elapsed >= duration :
		_ending = true
		_clear_bullets()
		end_turn()


# 重写基类 end_turn：不销毁自己，而是把 turn_index 在两个回合之间循环，
# 然后交给战斗菜单。这样同一个回合场景可以一直复用。
func end_turn(state : String = "Button") -> void:
	_ending = true
	_clear_bullets()
	var battle = _get_battle()
	if battle == null :
		return
	if battle.turns.is_empty() :
		return
	battle.turn_index = (battle.turn_index + 1) % battle.turns.size()
	BattleData.set_button_state(state)


# 发射第 wave 波弹幕。
func _spawn_wave(wave : int) -> void:
	if _arena == null :
		return
	match pattern_id :
		1:
			_spawn_side_wave(wave)
		_:
			_spawn_rain_wave(wave)


# 星雨：在竞技场顶部等距排 5 个位置，随机空出 1 个位置，其余各落一颗星。
func _spawn_rain_wave(_wave : int) -> void:
	var center : Vector2 = _arena.global_position
	var usable_width : float = _arena.left + _arena.right
	var spacing : float = usable_width / 5.0
	var gap_slot : int = randi_range(0, 4)
	var top_y : float = center.y - _arena.up - 18.0
	for i : int in 5 :
		if i == gap_slot :
			continue
		var x : float = center.x - _arena.left + spacing * (float(i) + 0.5) \
			+ randf_range(-10.0, 10.0)
		var start : Vector2 = Vector2(x, top_y - randf_range(0.0, 10.0))
		var velocity : Vector2 = Vector2(randf_range(-12.0, 12.0), \
			bullet_speed + randf_range(0.0, 25.0))
		_spawn_bullet(start, velocity, Color(1.0, 0.93, 0.6))


# 两侧星矢：左右交替，每次从三条水平通道里随机留一条空道，其余两颗横穿竞技场。
func _spawn_side_wave(wave : int) -> void:
	var center : Vector2 = _arena.global_position
	var from_left : bool = wave % 2 == 0
	var start_x : float = center.x - _arena.left - 18.0 if from_left \
		else center.x + _arena.right + 18.0
	var direction_x : float = 1.0 if from_left else -1.0
	var lane_gap : int = randi_range(0, 2)
	var lanes : Array[float] = [-_arena.up * 0.62, 0.0, _arena.up * 0.62]
	for i : int in 3 :
		if i == lane_gap :
			continue
		var start : Vector2 = Vector2(start_x, center.y + lanes[i] \
			+ randf_range(-6.0, 6.0))
		var velocity : Vector2 = Vector2(direction_x * bullet_speed, 0.0)
		_spawn_bullet(start, velocity, Color(0.72, 0.94, 1.0))


# 实例化一颗 LumiBullet，设置外观/判定参数后加入本回合节点。
func _spawn_bullet(pos : Vector2, velocity : Vector2, tint : Color) -> void:
	var bullet = BULLET_SCENE.instantiate()
	if bullet == null :
		return
	add_child(bullet)
	bullet.global_position = pos
	bullet.setup(velocity, bullet_damage, 8.0, tint)


# 清掉本回合节点下仍在飞行的子弹。
func _clear_bullets() -> void:
	for child in get_children() :
		if child is BattleBullet :
			child.queue_free()


# 供遭遇战在死亡/结束时清理所有回合的子弹。
func clear_bullets() -> void:
	_clear_bullets()
