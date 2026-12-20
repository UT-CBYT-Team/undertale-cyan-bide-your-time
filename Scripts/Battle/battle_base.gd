# ============================================================================
# 文件：Scripts/Battle/battle_base.gd
# 作用：战斗场景抽象基类（class_name：Battle，@abstract）。
# 读码提示：每个具体战斗继承它，实现攻击、受击、行动、物品、饶恕和逃跑等钩子。
# 读码提示：基类还提供对 button/menu 及敌人列表的只读查询辅助函数。
# ============================================================================
#
@abstract
class_name Battle extends Node2D


# 战斗界面中通过 TextTyper 显示的说明文本（支持自定义标签）。
@export_multiline() var display_name : String = ""
# 当前回合在 turns 数组中的索引；BattleTurnBase.end_turn() 会自增。
@export var turn_index : int = 0
# 是否允许逃跑；battle_menu_info 用来决定 FLEE 选项是否可见。
@export var can_flee : bool = false
# 敌人列表与回合脚本列表；具体战斗场景在编辑器中填入。
@export var enemies : Array[BattleEnemy]
@export var turns : Array[BattleTurn]
# 战斗内各子节点引用：按钮、玩家灵魂、HUD、竞技场、菜单、对话与敌人对话。
@export var button : Node2D
@export var player : Node2D
@export var ui : Node2D
@export var arena : Node2D
@export var menu : Node2D
@export var dialog : Node2D
@export var enemy_dialog : Node2D


# 抽象钩子：攻击即将命中前的回调，具体战斗实现演出或判定。
@abstract
func is_about_to_attack()


# 抽象钩子：攻击判定进行中的每帧回调。
@abstract
func is_attacking()


# 抽象钩子：显示伤害数字/弹窗。
@abstract
func damage_popup()


# 抽象钩子：攻击结束后的结算回调；mode 由具体战斗定义（测试场景使用 -1 与 1）。
@abstract
func after_dealing_damage(mode)


# 抽象钩子：玩家在 ACT 菜单确认某行动后调用，参数为去掉 "* " 前缀的动作名。
@abstract
func enemy_action_dialog(_slot)


# 抽象钩子：玩家在 ITEM 菜单确认物品后调用，参数为选中的 BaseItem（也兼容外部传入显示名）。
@abstract
func item_dialog(_slot)


# 抽象钩子：玩家在 MERCY 菜单选择饶恕后调用，参数表示是否可饶恕。
@abstract
func after_choosing_spare(can_spare)


# 抽象钩子：玩家在 MERCY 菜单选择逃跑后调用。
@abstract
func after_choosing_flee()


# 判断敌人索引是否有效且对象仍然存在。
func _has_enemy(ind : int) -> bool:
	return ind >= 0 and ind < enemies.size() and is_instance_valid(enemies[ind])


# 转发到 menu.new_slice_animation()；menu 无效时返回 null。
func new_slice_animation(pos : Vector2 = Vector2(0.0, 0.0), \
	angle : float = 0.0) -> Variant:
	if !is_instance_valid(menu) :
		return
	return menu.new_slice_animation(pos, angle)


# 返回主菜单按钮当前选中项（1..4），button 无效时返回 0。
func get_button_select() -> int:
	if !is_instance_valid(button) :
		return 0
	return button.select


# 返回 menu.select（battle_menu_info 里的敌人选择索引），menu 无效时返回 0。
func get_enemy_choice() -> int:
	if !is_instance_valid(menu) :
		return 0
	return menu.select


# 按 get_enemy_choice() 返回当前敌人对象；enemies 为空或索引无效时返回 null。
func get_targeted_enemy() -> BattleEnemy:
	if enemies.is_empty() :
		return null
	var index : int = get_enemy_choice()
	if !_has_enemy(index) :
		return null
	return enemies[index]


# 返回指定索引敌人的显示名；对象无效时返回空字符串。
func get_enemy_name(ind : int) -> String:
	if !_has_enemy(ind) :
		return ""
	return enemies[ind].enemy_name


# 返回指定敌人的最大 HP；对象无效时返回 0.0。
func get_enemy_maxhp(ind : int) -> float:
	if !_has_enemy(ind) :
		return 0.0
	return enemies[ind].enemy_maxhp


# 返回指定敌人的当前 HP；对象无效时返回 0.0。
func get_enemy_hp(ind : int) -> float:
	if !_has_enemy(ind) :
		return 0.0
	return enemies[ind].enemy_hp


# 返回指定敌人的行动名数组，对象无效时返回空数组。
func get_enemy_action_array(ind : int) -> Array:
	if !_has_enemy(ind) :
		return []
	return enemies[ind].enemy_action


# 返回指定敌人的行动名数量，对象无效时返回 0。
func get_enemy_action_array_size(ind : int) -> int:
	if !_has_enemy(ind) :
		return 0
	return enemies[ind].enemy_action.size()


# 返回指定敌人、指定索引的行动名；敌人对象无效或行动列表为空/索引越界时返回空字符串。
func get_enemy_action(enemy_ind : int, action_ind : int) -> String:
	if !_has_enemy(enemy_ind) :
		return ""
	var actions : Array[String] = enemies[enemy_ind].enemy_action
	if action_ind < 0 or action_ind >= actions.size() :
		return ""
	return actions[action_ind]


# 读取 menu._action_slot，即 ACT 菜单确认时记录的动作名；menu 无效时返回空字符串。
func get_target_enemy_action() -> String:
	if !is_instance_valid(menu) :
		return ""
	return str(menu._action_slot)


# 读取 menu._item_slot，即 ITEM 菜单确认时记录的物品名；menu 无效时返回空字符串。
func get_target_item() -> String:
	if !is_instance_valid(menu) :
		return ""
	return str(menu._item_slot)


# 读取 menu.attack_accuracy（瞄准阶段计算的命中率），menu 无效时为 0。
func get_attack_accuracy() -> float:
	if !is_instance_valid(menu) :
		return 0.0
	return menu.attack_accuracy
