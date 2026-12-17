# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.gd
# 作用：Bamboo 遭遇战的空壳。只接通必要节点和流程起点。
# 说明：带 [占位符] 的地方就是需要填写 Bamboo 内容的位置；当前全部留空。
#      还没有搬 LUMI 的行动、物品、饶恕或弹幕逻辑。
# ============================================================================
extends Battle

const RETURN_SCENE_PATH : String = "res://Scenes/Rooms/RoomTest1/room_test_1.tscn"
const TITLE_SCENE_PATH : String = "res://Scenes/Menu/menu.tscn"

# 伤害数字和 MISS 文字显示在敌人上方的位置。
const DAMAGE_POPUP_OFFSET : Vector2 = Vector2(0.0, -18.0)
# MISS 显示后停一下再进入敌人回合，避免敌人气泡压住文字。
const MISS_ROUND_DELAY : float = 0.55

# 本场胜利奖励。只在这里改，不要散落在函数里。
const VICTORY_EXP : float = 30.0
const VICTORY_GOLD : int = 15

@onready var enemy : BattleEnemy = $Bamboo
@onready var turn : BattleTurn = $BambooTurn
@onready var battle_damage : BattleDamage = $BattleDamage
@onready var enemy_sprite : Sprite2D = $Bamboo/Sprite2D

# 玩家侧对话框关闭后要执行的回调。
var _after_player_dialog : Callable = Callable()
# FIGHT：damage_popup() 算好伤害，after_dealing_damage() 再扣血。
var _pending_damage : int = 0
# ACT：“交流”的次数，用来开启 Spare。
var _talk_count : int = 0
# 防止战斗结束后再被输入或回合脚本重复触发结局。
var _battle_over : bool = false
# 防止胜利奖励重复发放。
var _reward_given : bool = false



func _ready() -> void:
	# 本场 Bamboo 的数据。将来要改 HP、名字或行动，就改这里。
	enemy.enemy_name = "Bamboo"
	enemy.enemy_maxhp = 100.0
	enemy.enemy_hp = 100.0
	enemy.can_spare = false
	enemy.enemy_action.assign(["查看", "交流"])

	# 允许逃跑；MERCY 里才会出现 FLEE。
	can_flee = true

	# 用代码注册敌人和回合，避免“场景里忘了填”的问题。
	enemies.assign([enemy])
	turns.assign([turn])

	# 从大地图切进来时，BattleData 可能仍保留上一场的状态。
	BattleData.set_state("Player")
	BattleData.set_button_state("Button")


# ----------------------------------------------------------------------------
# FIGHT：只接上刀光，伤害与结算全部留空。
# ----------------------------------------------------------------------------
func is_about_to_attack() -> void:
	new_slice_animation(enemy.position)


func is_attacking() -> void:
	pass


func damage_popup() -> void:
	# [占位符] 计算这次攻击的伤害，再调用 battle_damage.show_number(...) 等显示。
	pass


func after_dealing_damage(_mode) -> void:
	# [占位符] 命中 / MISS、扣除敌人 HP、死亡与胜利结算。
	# 目前直接回 Button，避免攻击后卡在结算阶段。
	BattleData.set_button_state("Button")


# ----------------------------------------------------------------------------
# ACT / ITEM / MERCY：Bamboo 的选项内容全部留空。
# ----------------------------------------------------------------------------
func enemy_action_dialog(_slot) -> void:
	# [占位符] 根据行动名 _slot 填写行动台词和效果；
	# 可用 _show_player_dialog([...], Callable(self, "_begin_enemy_phase")) 继续流程。
	BattleData.set_button_state("Button")


func item_dialog(_slot) -> void:
	# [占位符] 物品效果。
	BattleData.set_button_state("Button")


func after_choosing_spare(_can_spare) -> void:
	# [占位符] 饶恕条件，以及饶恕成功 / 失败后的对话和结局。
	BattleData.set_button_state("Button")


func after_choosing_flee() -> void:
	# [占位符] 逃跑条件，以及逃跑成功 / 失败后的结局。
	BattleData.set_button_state("Button")


# ----------------------------------------------------------------------------
# 通用生命周期：对话显示与对话结束后的回调。
# ----------------------------------------------------------------------------
func _show_player_dialog(lines : Array, after : Callable = Callable()) -> void:
	var battle_dialog = dialog
	if !is_instance_valid(battle_dialog):
		return
	battle_dialog.dialog_list.clear()
	for line in lines:
		battle_dialog.dialog_add(str(line))
	_after_player_dialog = after
	battle_dialog.dialog_start()


func _on_battle_dialog_dialog_finished() -> void:
	var callback : Callable = _after_player_dialog
	_after_player_dialog = Callable()
	if callback.is_valid():
		callback.call()


func _on_battle_enemy_dialog_dialog_finished() -> void:
	# 敌人气泡播完后正式进入弹幕阶段。
	BattleData.set_button_state("EnemyTurn")


func _begin_enemy_phase() -> void:
	# 进入敌人回合；BambooTurn 目前是空壳，填好弹幕后才会真正有内容。
	if turns.is_empty():
		BattleData.set_button_state("Button")
		return
	BattleData.set_button_state("EnemyDialog")
