# ============================================================================
# 文件：Scenes/Battle/Button/battle_button.gd
# 作用：战斗主菜单四个按钮（FIGHT / ACT / ITEM / MERCY）的输入与高亮控制。
# 读码提示：select 为 1..4；只有 BattleData.state 为 Player 且 button_state 为 Button 时才响应左右与确认。
# 读码提示：no_item 用于切换物品按钮的图标帧；物品栏为空时会拦截进入 ITEM 子菜单。
# ============================================================================
#
extends Node2D


@export var fight_button : AnimatedSprite2D
@export var act_button : AnimatedSprite2D
@export var item_button : AnimatedSprite2D
@export var mercy_button : AnimatedSprite2D
@export var fight_marker : Marker2D
@export var act_marker : Marker2D
@export var item_marker : Marker2D
@export var mercy_marker : Marker2D


const SND_CHOOSE = preload("uid://suyat3ua5s23")
const SND_CONFIRM = preload("uid://bxw3hsmxibamf")


var select : int = 1


var no_item : int = 0


# 每帧根据物品栏是否有物品更新 no_item，并刷新选中动画与按钮精灵帧。
func _process(_delta: float) -> void:
	if GameData.player_inventory_capacity > 0 :
		no_item = 0
	else:
		no_item = 1
	_select_animation()
	_sprite_animation()


# 仅在 Player + Button 状态处理左右切换和循环；confirm 时设置对应子状态：1/2 进入 EnemyChoice，3 调 menu.item_load() 后进 ItemChoice，4 调 menu.load_mercy() 后进 MercyChoice。
func _select_animation() -> void:
	var battle_menu : Array = get_tree().get_nodes_in_group("BattleMenu")
	if BattleData.state == "Player" and BattleData.button_state == "Button" :
		if Input.is_action_just_pressed("left"):
			select -= 1
			GlobalSoundPlayer.play_sound(SND_CHOOSE)
			if select < 1 :
				select = 4
		elif Input.is_action_just_pressed("right"):
			select += 1
			GlobalSoundPlayer.play_sound(SND_CHOOSE)
			if select > 4 :
				select = 1
		elif Input.is_action_just_pressed("confirm"):
			# 物品栏为空时禁止进入 ITEM 子菜单，避免空白面板消耗回合。
			if select == 3 and GameData.player_inventory_capacity <= 0 :
				return
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
			match select :
				1:
					BattleData.button_state = "EnemyChoice"
				2:
					BattleData.button_state = "EnemyChoice"
				3:
					if !battle_menu.is_empty() :
						battle_menu[0].item_load()
					BattleData.button_state = "ItemChoice"
				4:
					if !battle_menu.is_empty() :
						battle_menu[0].mercy_select = 1
						battle_menu[0].load_mercy()
					BattleData.button_state = "MercyChoice"
			if battle_menu.is_empty() :
				return
			if battle_menu[0]._skip is bool :
				battle_menu[0]._skip = true


# 把玩家灵魂放到当前选择按钮的 Marker2D 上，并按选中项切换四个按钮的动画帧；非 Player 状态时 select 回到 1 并清空高亮帧。
func _sprite_animation() -> void:
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if player.is_empty() :
		return
	if BattleData.state == "Player" :
		if BattleData.button_state == "Button" :
			match select :
				1:
					player[0].global_position = fight_marker.global_position
				2:
					player[0].global_position = act_marker.global_position
				3:
					player[0].global_position = item_marker.global_position
				4:
					player[0].global_position = mercy_marker.global_position
		match select :
			1:
				fight_button.frame = 1
				act_button.frame = 0
				item_button.frame = no_item * 2
				mercy_button.frame = 0
			2:
				fight_button.frame = 0
				act_button.frame = 1
				item_button.frame = no_item * 2
				mercy_button.frame = 0
			3:
				fight_button.frame = 0
				act_button.frame = 0
				item_button.frame = no_item * 2 + 1
				mercy_button.frame = 0
			4:
				fight_button.frame = 0
				act_button.frame = 0
				item_button.frame = no_item * 2
				mercy_button.frame = 1
	else:
		select = 1
		fight_button.frame = 0
		act_button.frame = 0
		item_button.frame = no_item * 2
		mercy_button.frame = 0
