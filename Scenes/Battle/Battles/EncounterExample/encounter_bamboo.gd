# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.gd
# 作用：Bamboo 遭遇战的空壳。只接通必要节点和流程起点。
# 说明：带 [占位符] 的地方就是需要填写 Bamboo 内容的位置；当前全部留空。
#      还没有搬 LUMI 的行动、物品、饶恕或弹幕逻辑。
# ============================================================================
extends Battle

@onready var enemy : BattleEnemy = $Bamboo
@onready var turn : BattleTurn = $BambooTurn
@onready var battle_damage : BattleDamage = $BattleDamage

# 玩家对话框关闭后要执行的回调。
var _after_player_dialog : Callable = Callable()


func _ready() -> void:
	# 模板只有一个敌人和一个回合节点；后续可直接改成多个。
	if enemies.is_empty():
		enemies.assign([enemy])
	if turns.is_empty():
		turns.assign([turn])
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
