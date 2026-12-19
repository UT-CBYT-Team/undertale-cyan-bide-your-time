# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterBamboo/bamboo_turn.gd
# 作用：Bamboo 的敌人回合。先显示气泡台词，再定时从上方落下竹叶弹幕。
# 本场只有一个回合，因此自己重写 end_turn()：循环 turn_index，不 queue_free。
# ============================================================================
class_name BambooTurn
extends BattleTurn

@onready var battle_arena: BattleArena = $"../BattleArena"
@onready var encounter_bamboo: Battle = $".."

const BULLET_SCENE : PackedScene = preload(\
	"res://Scenes/Battle/Bullets/BambooBullet/bamboo_bullet.tscn")
const FIRST_WAVE_DELAY : float = 0.2
const WAVE_INTERVAL : float = 0.45
const WAVE_COUNT : int = 6
const DURATION : float = 3.0
const BULLET_SPEED : float = 145.0
const BULLET_DAMAGE : int = 4
const BULLET_LIFETIME : float = 8.0
const BULLET_TINT : Color = Color(0.72, 1.0, 0.62)

var _battle = null
var _soul : BattlePlayerSoul = null
var _arena : BattleArena = null
var _elapsed : float = 0.0
var _next_wave_time : float = 0.0
var _waves_fired : int = 0
var _ending : bool = false


func _get_battle():
	var battles : Array = get_tree().get_nodes_in_group("Battle")
	if battles.is_empty():
		return null
	return battles[0]

var lines : String
var counter := 0   #计数说哪句台词

# 敌人气泡阶段：由 BattleMenu 调一次。
func turn_dialog() -> void:
	var battle = _get_battle()
	if battle == null:
		return
	var enemy_dialog = battle.enemy_dialog
	enemy_dialog.wide_dir = 0
	
	match encounter_bamboo.action:
		"查看":
			if randf() <= 0.3:
				lines = "[*]你为什么长这么高?"
			elif randf() <= 0.5: lines = "[*]沙沙"
			else: lines = "[*]竹...竹子"

		"摸头":
			lines = "[*]被摸头就长不高了..."
			
		"夸夸":
			if randf() <= 0.5: lines = "[*]唔..."
			else: lines = "[*]嘿嘿..."
			
		_:
			if randf() <= 0.5:
				lines = "[*]要断掉了..."
			else: lines = "[*]本来就没长多少节..."
	enemy_dialog.dialog_add(lines)
	enemy_dialog.dialog_start()

var place := [1,3,5]

# EnemyTurn 开始时调一次。
func turn_start() -> void:
	var tween = get_tree().create_tween()
	tween.tween_property(battle_arena, "right", 65, 0.5)
	tween.parallel().tween_property(battle_arena, "left", 65, 0.5)
	tween.parallel().tween_property(battle_arena, "up", 87, 0.5)
	tween.parallel().tween_property(battle_arena, "down", 87, 0.5)
	_battle = _get_battle()
	_elapsed = 0.0
	_next_wave_time = FIRST_WAVE_DELAY
	_waves_fired = 0
	_ending = false

	var souls : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if !souls.is_empty():
		_soul = souls[0]
	var arenas : Array = get_tree().get_nodes_in_group("BattleArena")
	if !arenas.is_empty():
		_arena = arenas[0]

	_clear_bullets()
	
	for i in range(0,2):
		var bullet = BULLET_SCENE.instantiate()
		bullet.position.x = (place[randi_range(0,2)] + i) * 20 + 255
		bullet.position.y = 320
		add_child(bullet)
		bullet.sprite.play("attack")
	


# EnemyTurn 期间每帧调用。
func turn_process(delta : float) -> void:
	if _ending or _battle == null or _soul == null or _arena == null:
		return

	# HP 归零时由本回合负责通知遭遇战，避免战斗脚本每帧自己检查。
	if GameData.player_hp <= 0.0:
		_ending = true
		_clear_bullets()
		_battle.on_player_defeated()
		return

	_elapsed += delta

	if _elapsed >= DURATION:
		_ending = true
		_clear_bullets()
		end_turn()


# 重写继承自 BattleTurnBase 的 end_turn()：只切换回下一个回合和按钮状态，不释放自己。
func end_turn(state : String = "Button") -> void:
	_ending = true
	_clear_bullets()
	var battle = _get_battle()
	if battle == null or battle.turns.is_empty():
		return
	battle.turn_index = (battle.turn_index + 1) % battle.turns.size()
	BattleData.set_button_state(state)


func _clear_bullets() -> void:
	for child in get_children():
		if child is BattleBullet:
			child.queue_free()


# 供 encounter_bamboo.gd 的 _clear_all_bullets() 调用。
func clear_bullets() -> void:
	_clear_bullets()
