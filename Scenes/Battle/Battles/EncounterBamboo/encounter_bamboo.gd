# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterBamboo/encounter_bamboo.gd
# 作用：Bamboo 遭遇战的行动与回合接线，外加一份怪物糖果发放、使用、清理示例。
# 说明：物品单独定义效果，此脚本不按名称判断效果；使用后交给共用菜单流程。
# ============================================================================
extends Battle

const TITLE_SCENE_PATH : String = "res://Scenes/Menu/menu.tscn"
# 战斗结束后返回的大地图场景；放到别的房间时在检查器里修改。
@export_file("*.tscn") var return_scene_path : String = \
	"res://Scenes/Rooms/RoomTest1/room_test_1.tscn"

#受击动画所需素材
@onready var sprite_2d: Sprite2D = $Bamboo/Sprite2D
const BAMBOO_HIT = preload("uid://qbaoqmfdnfyj")
const BAMBOO_IDLE = preload("uid://doyj43l3xt5sq")

#背景音乐
@onready var bgm: AudioStreamPlayer2D = $bgm
var music =true

# 伤害数字和 MISS 文字显示在敌人上方的位置。
const DAMAGE_POPUP_OFFSET : Vector2 = Vector2(0.0, -18.0)
# MISS 显示后停一下再进入敌人回合，避免敌人气泡压住文字。
const MISS_ROUND_DELAY : float = 0.55

# 本场胜利奖励。只在这里改，不要散落在函数里。
const VICTORY_EXP : float = 30.0
const VICTORY_GOLD : int = 15
# 本场示例：有空格时发一颗怪物糖果，离场时退回仍在背包里、未使用的这一份。
# 回血与提示文案沿用 ItemMonsterCandy 的 DATA；共用 _used() 结算，这里不判断具体物品。
const SAMPLE_ITEM_ID : StringName = &"item:monster_candy"

@onready var enemy : BattleEnemy = $Bamboo
@onready var turn : BattleTurn = $BambooTurn
@onready var battle_damage : BattleDamage = $BattleDamage
@onready var enemy_sprite : Sprite2D = $Bamboo/Sprite2D

# 玩家侧对话框关闭后要执行的回调。
var _after_player_dialog : Callable = Callable()
# FIGHT：damage_popup() 算好伤害，after_dealing_damage() 再扣血。
var _pending_damage : int = 0
# 防止战斗结束后再被输入或回合脚本重复触发结局。
var _battle_over : bool = false
# 防止胜利奖励重复发放。
var _reward_given : bool = false
# 记住本场发的是哪一份；按对象判断，不能只看名字或槽号。
var _sample_item : BaseItem = null
var _sample_used : bool = false

func _process(delta: float) -> void:
	if music:
		if !bgm.playing: bgm.play()

func _ready() -> void:
	bgm.play()
	# 从大地图切进来时，BattleData 可能仍保留上一场的状态。
	BattleData.set_state("Player")
	BattleData.set_button_state("Button")
	var sample_index : int = -1
	if is_instance_valid(_sample_item):
		sample_index = GameData.player_inventory.find(_sample_item)
	if sample_index >= 0 and (sample_index == 0 or not _sample_used):
		# 仍在原槽，或使用前面的物品后左移一槽；同一次遭遇不叠发。
		return
	# 旧对象已离场、移了位置或上一场已经用过／退回，这次重新发放。
	_grant_sample_item()
	# 直接同步最终的开场白，避免延迟改写导致菜单已缓存旧文本。
	display_name = "[*]竹子的清香在空气中进发"



func _grant_sample_item() -> void:
	var item : BaseItem = ItemDB.new_instance(SAMPLE_ITEM_ID)
	if item != null and GameData.add_inventory(item) == OK:
		_sample_item = item
		_sample_used = false


func _clear_sample_item() -> void:
	_sample_item = null
	_sample_used = false

var base_y : float
# ----------------------------------------------------------------------------
# FIGHT：只接上刀光，伤害与结算全部留空。
# ----------------------------------------------------------------------------
func is_about_to_attack() -> void:
	if _battle_over:
		return
	new_slice_animation(enemy.position)
	sprite_2d.texture = BAMBOO_HIT
	sprite_2d.position = Vector2(-4.0, 2.0)
	base_y = sprite_2d.position.y
	var tween = create_tween()
	for i in range(0,50):
		tween.tween_property(sprite_2d, "position:y", base_y + randf_range(-5, 5), 0.02)
	await get_tree().create_timer(1).timeout
	if _battle_over or !is_inside_tree() or !is_instance_valid(sprite_2d):
		return
	sprite_2d.position = Vector2(0,0)
	sprite_2d.texture = BAMBOO_IDLE


func is_attacking() -> void:
	pass


func damage_popup() -> void:
	if _battle_over:
		return

	# get_attack_accuracy() 是菜单根据判定条算出的倍率（越靠近中心越高，0..1）；原版伤害显示使用像素字图集。
	var accuracy : float = clampf(get_attack_accuracy(), 0.0, 1.0)
	var base_damage : float = GameData.player_at + GameData.get_weapon_atk()
	_pending_damage = maxi(1, int(round(base_damage * accuracy)))

	# 让 Bamboo 的贴图闪红；伤害数字盖在 Bamboo 上方。
	GlobalSoundPlayer.play_sound(preload("uid://dqefyncghj5lh"))
	_flash_enemy()
	battle_damage.show_number(_pending_damage, enemy.position + DAMAGE_POPUP_OFFSET)


func after_dealing_damage(mode) -> void:
	if _battle_over:
		return

	if mode != 1:
		# 判定条走空：显示原版 MISS 字图，停一下再让敌人行动。
		battle_damage.show_miss(enemy.position + DAMAGE_POPUP_OFFSET)
		await get_tree().create_timer(MISS_ROUND_DELAY).timeout
		if _battle_over or !is_inside_tree():
			return
		battle_damage.hide_now()
		_begin_enemy_phase()
		return

	# 命中：这里才是真正扣敌人 HP 的地方。
	var damage : int = _pending_damage
	_pending_damage = 0
	enemy.enemy_hp = maxf(0.0, enemy.enemy_hp - float(damage))

	if enemy.enemy_hp <= 0.0:
		_wait_then_win()
	else:
		_begin_enemy_phase()


func _wait_then_win() -> void:
	# 让最后一刀的伤害数字停留一下，再出胜利对话。
	await get_tree().create_timer(0.6).timeout
	if _battle_over or !is_inside_tree():
		return
	enemy_sprite.modulate = Color(0.338, 0.385, 0.417, 1.0)
	_finish_battle("victory")


func _flash_enemy() -> void:
	if !is_instance_valid(enemy_sprite):
		return
	enemy_sprite.modulate = Color(1.0, 0.45, 0.45)
	var tween := create_tween()
	tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.2)

var action : String

# ----------------------------------------------------------------------------
# ACT / ITEM / MERCY：Bamboo 的选项内容全部留空。
# ----------------------------------------------------------------------------
func enemy_action_dialog(_slot) -> void:
	if _battle_over:
		return

	action = str(_slot)
	var lines : Array[String] = []

	match action:
		"查看":
			lines = [
				"[*]小竹筒，hp70，7攻击，2防御。\n[*]似乎对长高很有执念。"
			]

		"摸头":
			lines = ["[*]你摸了摸他的头，他看起来很不开心。",]
			
		"夸夸":
			enemy.can_spare = true
			lines = ["[*]你夸它会长的很高，它看起来很高兴"]
			
		_:
			lines = ["[*]什么也没有发生。"]

	# 玩家侧对话结束后，交给敌人回合。
	_show_player_dialog(lines, Callable(self, "_begin_enemy_phase"))

func _refresh_mercy_label() -> void:
	var battle_menu = menu
	if is_instance_valid(battle_menu):
		battle_menu.load_mercy()

func item_dialog(_slot) -> void:
	if _battle_over:
		return
	# 菜单会传入选中的 BaseItem；同时兼容外部调用传入显示名（按名称查找）。
	var item : BaseItem = null
	var item_index : int = -1
	var item_name : String = ""
	if _slot is BaseItem:
		item = _slot as BaseItem
		if is_instance_valid(item):
			item_index = GameData.player_inventory.find(item)
			item_name = str(item._get_display_name())
	else:
		item_name = str(_slot)
		var fallback_index : int = -1
		for i : int in GameData.player_inventory.size():
			var candidate : BaseItem = GameData.player_inventory[i]
			if !is_instance_valid(candidate) or str(candidate._get_display_name()) != item_name:
				continue
			if is_instance_valid(_sample_item) and candidate == _sample_item:
				item_index = i
				break
			if fallback_index < 0:
				fallback_index = i
		if item_index < 0:
			item_index = fallback_index
		if item_index >= 0:
			item = GameData.player_inventory[item_index]
	var lines : Array[String] = []
	if item_index < 0 or !is_instance_valid(item):
		lines = ["[*]你摸了摸口袋，却没有找到它。"]
	else:
		item._used(item_index)
		if is_instance_valid(_sample_item) and item == _sample_item:
			_sample_used = true
		if item.used_text.is_empty():
			lines = ["[*]你使用了" + item_name + "。"]
		else:
			for line : String in item.used_text:
				lines.append(line)
		# 物品自身不再修改背包；由战斗入口统一在产生使用文本后按对象引用移除，避免双扣或误删左移后的物品。
		if not item.used_text.is_empty():
			GameData.remove_inventory_item(item)
		GlobalSoundPlayer.play_sound(preload("res://Assets/Sounds/heal.wav"))
	# 沿用本场原有流程：显示使用结果后再进入敌方回合。
	_show_player_dialog(lines, Callable(self, "_begin_enemy_phase"))

func after_choosing_spare(can_spare) -> void:
	if _battle_over:
		return

	# 菜单里的 can_spare 表示“是否有任意敌人可饶恕”；本场只有一个敌人，
	# 所以还要检查本场 Bamboo 自己的开关。
	if can_spare and enemy.can_spare:
		enemy_sprite.modulate = Color(0.159, 0.493, 0.481, 1.0)
		GlobalSoundPlayer.play_sound(preload("uid://2xnmw6gai05w"))
		_finish_battle("spare")
	else:
		_show_player_dialog(
			[
				"[*]你试着饶恕 Bamboo……",
				"[*]但他拒绝了",
			],
			Callable(self, "_begin_enemy_phase")
		)


func after_choosing_flee() -> void:
	if _battle_over:
		return
	# 根节点已勾选 can_flee，所以 FLEE 必定成功。
	_finish_battle("flee")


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
	if _battle_over:
		return
	BattleData.set_button_state("EnemyTurn")


func _begin_enemy_phase() -> void:
	if _battle_over:
		return
	BattleData.set_button_state("EnemyDialog")

func _finish_battle(ending : String) -> void:
	if _battle_over:
		return
	bgm.queue_free()
	music = false
	_battle_over = true
	_clear_all_bullets()
	if is_instance_valid(battle_damage):
		battle_damage.hide_now()

	var lines : Array[String] = []
	var leave_callback : Callable = Callable(self, "_return_to_overworld")

	match ending:
		"spare":
			lines = [
				"[*]你饶恕了 Bamboo。\n[*]竹小筒看起来很开心",
			]
		"flee":
			lines = [
				"[*]逃跑了",
			]
		"victory":
			lines = [
				"[*]你打败了 Bamboo！",
				"[*]获得 %d EXP 和 %d G。" % [int(VICTORY_EXP), VICTORY_GOLD],
			]
			if !_reward_given:
				_reward_given = true
				GameData.player_exp += VICTORY_EXP
				GameData.player_gold += VICTORY_GOLD
			
		"death":
			lines = [
				"[*]你的灵魂碎裂了……",
				"[*]（演示）确认后恢复满 HP，\n[align]并返回标题画面。",
			]
			leave_callback = Callable(self, "_leave_after_death")
		_:
			lines = ["[*]战斗结束了。"]

	_show_player_dialog(lines, leave_callback)


func on_player_defeated() -> void:
	# 由 bamboo_turn.gd 在检测到 GameData.player_hp <= 0 时调用。
	if _battle_over:
		return
	_clear_all_bullets()
	_finish_battle("death")


func _clear_all_bullets() -> void:
	for current_turn in turns:
		if is_instance_valid(current_turn) and current_turn.has_method("clear_bullets"):
			current_turn.clear_bullets()


func _return_to_overworld() -> void:
	# 胜利、饶恕和逃跑仍走原来的回图流程；只清理这场的示例物品。
	_settle_sample_item()
	var path : String = return_scene_path
	if path.is_empty() :
		path = "res://Scenes/Rooms/RoomTest1/room_test_1.tscn"
	SceneManager.goto_scene_path(path)


func _leave_after_death() -> void:
	# 这是演示用死亡处理：恢复满 HP 回标题。示例糖也在此结算。
	_settle_sample_item()
	# 正式项目里可以在这里换成读档、Game Over 场景或回到最近存档点。
	GameData.player_hp = GameData.player_maxhp
	SceneManager.goto_scene_path(TITLE_SCENE_PATH)


func _settle_sample_item() -> void:
	# 未使用的赠品移入箱子就继续留在那里，不隔箱删除。
	if not is_instance_valid(_sample_item) or _sample_used:
		_clear_sample_item()
		return
	var sample_index : int = GameData.player_inventory.find(_sample_item)
	if sample_index >= 0:
		# 按引用退回这一份，不按名称清理原糖果或别的同名物品。
		GameData.remove_item_form_inventory(sample_index)
	_clear_sample_item()
