# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterLumi/encounter_lumi.gd
# 作用：完整可运行的示例遭遇战，继承抽象基类 Battle。
# 演示内容：
#   - 注册敌人和两个可循环复用的敌人回合；
#   - ACT 行动（Check / Sing / Reason）的对话与效果；
#   - FIGHT 命中、MISS、击杀；
#   - ITEM 使用背包里的物品；
#   - MERCY 的 Spare 条件与 FLEE；
#   - 玩家死亡、战斗胜利后的收尾和返回大地图。
#
# 重要：玩家名字、等级、HP、AT、物品等全部来自 Autoload GameData。
# 切到战斗场景时它们不会随之销毁，战斗脚本直接读写同一份全局数据，所以
# 不需要再写任何“传入参数”的代码。离开战斗时把当前场景切回大地图即可。
# ============================================================================
extends Battle


const TITLE_SCENE_PATH : String = "res://Scenes/Menu/menu.tscn"
# 伤害数字以 LUMI 的位置为基准稍微上移，盖在它头顶/额头附近。
const DAMAGE_POPUP_OFFSET : Vector2 = Vector2(0.0, -18.0)
# MISS 是原版字图显示，展示完这一小段再进入敌人对话，避免气泡压住它。
const MISS_ROUND_DELAY : float = 0.55

# 战斗结束后返回的大地图场景；可在检查器里改成自己的房间。
@export_file("*.tscn") var return_scene_path : String = \
	"res://Scenes/Rooms/RoomTest1/room_test_1.tscn"

@onready var lumi : LumiEnemy = $Lumi
@onready var turn_rain : LumiTurn = $LumiTurnRain
@onready var turn_sides : LumiTurn = $LumiTurnSides
@onready var battle_damage : BattleDamage = $BattleDamage

# 正在等待玩家确认的“玩家侧对话框”结束后要执行的函数。
var _after_player_dialog : Callable = Callable()
# 受伤 / 击杀结算用：damage_popup() 算好后暂存，after_dealing_damage(1) 再扣血。
var _pending_damage : int = 0
var _battle_over : bool = false
# Sing 的次数；达到 2 次就开启 Spare。
var _calm : int = 0
# 防止重复发奖励。
var _reward_given : bool = false


# 注册敌人、回合和各种运行时引用。战斗场景就绪时调用一次。
func _ready() -> void:
	# Battle.enemies / Battle.turns 都是导出数组，编辑器中也能直接填。
	# 这里用代码注册，方便在一处看清“敌人是谁、回合有哪几个”。
	if enemies.is_empty() :
		enemies.assign([lumi])
	if turns.is_empty() :
		turns.assign([turn_rain, turn_sides])
	# 从大地图进入时 BattleData 可能还留着旧状态，先同步回 Player + Button。
	BattleData.set_state("Player")
	BattleData.set_button_state("Button")


# ---------------------------------------------------------------------------
# Battle 的抽象钩子：FIGHT
# ---------------------------------------------------------------------------

# 玩家在瞄准条上按下确认时调用：在敌人身上播放斩击特效。
func is_about_to_attack() -> void:
	new_slice_animation(lumi.position)


# 攻击动画播放期间每帧调用，本例不需要额外处理。
func is_attacking() -> void:
	pass


# DealingDamageTimer（0.8s）超时后调用：计算并显示这一刀的伤害。
# 此时 attack_accuracy 已经在 battle_menu_info.fight_anim() 中算好。
func damage_popup() -> void:
	if _battle_over :
		return
	var accuracy : float = clampf(get_attack_accuracy(), 0.0, 1.0)
	var base_damage : float = GameData.player_at + GameData.get_weapon_atk()
	_pending_damage = maxi(1, int(round(base_damage * accuracy)))
	# 原版风格伤害数字：像素字图集直接盖在敌人身上；同时让敌人闪红，
	# 让“命中表现”和数字出现在同一时刻（扣 HP 仍由 after_dealing_damage 负责）。
	lumi.flash_hit()
	battle_damage.show_number(_pending_damage, lumi.position + DAMAGE_POPUP_OFFSET)


# AfterDealingDamageTimer（1.5s）超时后调用，参数 1=命中，-1=判定条走空。
# 这里真正扣敌人 HP；杀死了就进胜利对话，否则交给敌人回合。
func after_dealing_damage(mode) -> void:
	if _battle_over :
		return
	if mode != 1 :
		# 原版 MISS 图：展示一小段时间再进入敌人对话，避免气泡和它重叠。
		battle_damage.show_miss(lumi.position + DAMAGE_POPUP_OFFSET)
		await get_tree().create_timer(MISS_ROUND_DELAY).timeout
		if _battle_over or !is_inside_tree() :
			return
		battle_damage.hide_now()
		_begin_enemy_phase()
		return
	var damage : int = _pending_damage
	_pending_damage = 0
	lumi.enemy_hp = max(0.0, lumi.enemy_hp - float(damage))
	if lumi.enemy_hp <= 0.0 :
		lumi.set_defeated()
		_wait_then_win()
	else :
		_begin_enemy_phase()


# 击杀后短暂停顿，让伤害数字和敌人变暗被玩家看到，再进入胜利对话。
func _wait_then_win() -> void:
	await get_tree().create_timer(0.6).timeout
	if _battle_over or !is_inside_tree() :
		return
	_finish_battle("victory")


# ---------------------------------------------------------------------------
# Battle 的抽象钩子：ACT / ITEM / MERCY
# ---------------------------------------------------------------------------

# ACT 菜单确认后由 battle_menu_info 调用；_slot 是去掉 "* " 前缀的行动名。
func enemy_action_dialog(_slot) -> void:
	if _battle_over :
		return
	var action : String = str(_slot)
	var lines : Array[String] = []
	match action :
		"Check":
			lines = [
				"[*]LUMI  HP %d/%d  ATK 4  DEF 0" % [int(lumi.enemy_hp), int(lumi.enemy_maxhp)],
				"[*]一只由星光凝成的小精灵，\n[align]怕黑，也怕被遗忘。",
				"[*]它喜欢听歌。用 ACT 里的 Sing\n[align]可以让它放松。",
			]
		"Sing":
			_calm = mini(_calm + 1, 2)
			if lumi.can_spare :
				lines = [
					"[*]你继续轻声哼唱。",
					"[*]LUMI 安静地听着，\n[align]星光一明一灭。",
				]
			elif _calm >= 2 :
				# 【可饶恕条件】在这里把 can_spare 设为 true，并刷新 MERCY 标签颜色。
				lumi.can_spare = true
				_refresh_mercy_label()
				lines = [
					"[*]你轻轻唱起歌来。",
					"[*]LUMI 的星光变得温暖而安静，\n[align]它完全放松了。",
					"[*]现在选中 MERCY，Spare 会变黄，\n[align]可以饶恕它了。",
				]
			else :
				lines = [
					"[*]你轻轻唱起歌来。",
					"[*]LUMI 闪烁的节奏慢了下来。",
					"[*]它似乎还想再听一首……",
				]
		"Reason":
			# 另一种开启饶恕的方式：敌人 HP 不高于一半时讲道理才会成功。
			if lumi.can_spare :
				lines = [
					"[*]你温柔地看着 LUMI。",
					"[*]它已经不再害怕了。",
				]
			elif lumi.enemy_hp <= lumi.enemy_maxhp * 0.5 :
				lumi.can_spare = true
				_refresh_mercy_label()
				lines = [
					"[*]你试着和 LUMI 讲道理……",
					"[*]它已经没有力气逞强，放下了戒备。",
					"[*]现在可以在 MERCY 中饶恕它了。",
				]
			else :
				lines = [
					"[*]你试着和 LUMI 讲道理……",
					"[*]它还有力气逞强，听不进去。",
					"[*]先削弱它，或者用 Sing\n[align]让它冷静下来吧。",
				]
		_:
			lines = ["[*]什么也没有发生。"]
	# 玩家侧对话框显示完 -> 进入 EnemyDialog -> 敌人弹幕回合。
	_show_player_dialog(lines, Callable(self, "_begin_enemy_phase"))


# ITEM 菜单确认后调用；_slot 是选中的 BaseItem（兼容显示名回退查找）。
func item_dialog(_slot) -> void:
	if _battle_over :
		return
	# 菜单会传入选中的 BaseItem；同时兼容外部调用传入显示名（按名称查找第一件）。
	var item : BaseItem = null
	var item_index : int = -1
	var item_name : String = ""
	if _slot is BaseItem :
		item = _slot as BaseItem
		if is_instance_valid(item) :
			item_index = GameData.player_inventory.find(item)
			item_name = str(item._get_display_name())
	else :
		item_name = str(_slot)
		for i : int in GameData.player_inventory.size() :
			var candidate : BaseItem = GameData.player_inventory[i]
			if is_instance_valid(candidate) and str(candidate._get_display_name()) == item_name :
				item = candidate
				item_index = i
				break
	var lines : Array[String] = []
	if item_index == -1 or !is_instance_valid(item) :
		lines = ["[*]你摸了摸口袋，却没有找到它。"]
	else :
		# 物品的 _used() 只结算效果并写入 used_text；是否移除由战斗入口统一按对象引用处理。
		item._used(item_index)
		if item.used_text.is_empty() :
			lines = ["[*]你使用了" + item_name + "。"]
		else :
			for line in item.used_text :
				lines.append(str(line))
			GameData.remove_inventory_item(item)
	_show_player_dialog(lines, Callable(self, "_begin_enemy_phase"))

# MERCY -> Spare 后调用；can_spare 是 BattleMenu.load_mercy() 计算出的“是否有
# 任意敌人可饶恕”。本例只有一个敌人，所以直接用它作为唯一条件。
func after_choosing_spare(can_spare) -> void:
	if _battle_over :
		return
	if can_spare and lumi.can_spare :
		_finish_battle("spare")
	else :
		_show_player_dialog(
			["[*]你试着饶恕 LUMI……", "[*]但它还没有准备好。\n[align]先让它冷静下来吧！"],
			Callable(self, "_begin_enemy_phase"))


# MERCY -> Flee 后调用；本示例 can_flee=true，所以必定成功。
func after_choosing_flee() -> void:
	if _battle_over :
		return
	_finish_battle("flee")


# 修改 can_spare 后立即刷新 Spare 标签的颜色；真正打开 MERCY 时也会再次刷新。
func _refresh_mercy_label() -> void:
	var battle_menu = menu
	if is_instance_valid(battle_menu) :
		battle_menu.load_mercy()


# ---------------------------------------------------------------------------
# 对话回调与状态切换
# ---------------------------------------------------------------------------

# BattleDialog.dialog_finished 信号回调：玩家侧对话结束，执行等待中的后续动作。
func _on_battle_dialog_dialog_finished() -> void:
	var callback : Callable = _after_player_dialog
	_after_player_dialog = Callable()
	if callback.is_valid() :
		callback.call()


# BattleEnemyDialog.dialog_finished 信号回调：敌人台词说完，真正开始弹幕回合。
func _on_battle_enemy_dialog_dialog_finished() -> void:
	if _battle_over :
		return
	BattleData.set_button_state("EnemyTurn")


# 进入敌人回合的统一入口：先切到 EnemyDialog，让菜单在下一帧调用当前
# BattleTurn.turn_dialog() 显示气泡；气泡结束后的信号回调再切到 EnemyTurn。
func _begin_enemy_phase() -> void:
	if _battle_over :
		return
	BattleData.set_button_state("EnemyDialog")


# 显示玩家侧对话框；对话全部确认完后执行 after。
func _show_player_dialog(lines : Array, after : Callable = Callable()) -> void:
	var battle_dialog = dialog
	if !is_instance_valid(battle_dialog) :
		return
	battle_dialog.dialog_list.clear()
	for line in lines :
		battle_dialog.dialog_add(str(line))
	_after_player_dialog = after
	battle_dialog.dialog_start()


# ---------------------------------------------------------------------------
# 收尾：胜利 / 饶恕 / 逃跑 / 死亡
# ---------------------------------------------------------------------------

# 显示结束语，玩家确认后离开战斗。
func _finish_battle(ending : String) -> void:
	if _battle_over :
		return
	_battle_over = true
	_clear_all_bullets()
	if is_instance_valid(battle_damage) :
		battle_damage.hide_now()
	var lines : Array[String] = []
	var leave_callback : Callable = Callable(self, "_return_to_overworld")
	match ending :
		"spare":
			lines = [
				"[*]你饶恕了 LUMI。",
				"[*]它围着你转了一圈，\n[align]化作一簇温柔的星光。",
			]
		"flee":
			lines = [
				"[*]你趁 LUMI 眨眼的瞬间跑掉了。",
			]
		"victory":
			lines = [
				"[*]LUMI 的星光散成了点点星屑。",
				"[*]你打败了 LUMI！",
				"[*]获得 20 EXP 和 10 G。",
			]
			if !_reward_given :
				_reward_given = true
				GameData.player_exp += 20.0
				GameData.player_gold += 10.0
		"death":
			lines = [
				"[*]你的灵魂碎裂了……",
				"[*]（演示）确认后恢复满 HP，\n[align]并返回标题画面。",
			]
			leave_callback = Callable(self, "_leave_after_death")
		_:
			lines = ["[*]战斗结束了。"]
	_show_player_dialog(lines, leave_callback)


# 玩家 HP 归零时由 LumiTurn 调用：清弹幕并进入死亡对话。
func on_player_defeated() -> void:
	if _battle_over :
		return
	_clear_all_bullets()
	_finish_battle("death")


# 清理所有回合当前残留的子弹。
func _clear_all_bullets() -> void:
	for turn in turns :
		if is_instance_valid(turn) and turn.has_method("clear_bullets") :
			turn.clear_bullets()


# 正常结束：切回大地图。GameData 里的 HP、EXP、金币和消耗过的物品自然保留。
func _return_to_overworld() -> void:
	var path : String = return_scene_path
	if path.is_empty() :
		path = "res://Scenes/Rooms/RoomTest1/room_test_1.tscn"
	SceneManager.goto_scene_path(path)


# 演示用死亡处理：恢复满 HP 回到标题。正式项目可以在这里换成 Game Over
# 场景/读档，或者把玩家送回最近存档点。
func _leave_after_death() -> void:
	GameData.player_hp = GameData.player_maxhp
	SceneManager.goto_scene_path(TITLE_SCENE_PATH)
