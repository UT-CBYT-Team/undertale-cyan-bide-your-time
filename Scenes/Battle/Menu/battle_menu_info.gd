# ============================================================================
# 文件：Scenes/Battle/Menu/battle_menu_info.gd
# 作用：战斗界面主控制器（挂在 BattleMenu 节点上）。
# 读码提示：每帧在 _process 中依次驱动：对话框显示、敌人选择、攻击瞄准/演出、行动选择、物品选择、饶恕选择和回合流程。
# 读码提示：UI 列表（敌人、行动、物品）是运行时动态创建 Label 和 Marker2D；很多位置计算使用固定的 640x480 战斗布局坐标。
# 读码提示：大量状态切换直接读写 BattleData.button_state；阅读时把该字段当作战斗 UI 状态机的核心。
# ============================================================================
#
extends Node2D



@export var text_type : TextTyper
@export var enemy_control : Control
@export var fight_anim_control : Control
@export var enemy_action_control : Control
@export var item_control : Control
@export var mercy_control : Control
@export var item_page_label : Label
@export var item_container_1 : VBoxContainer
@export var item_container_2 : VBoxContainer
@export var enemy_container : VBoxContainer
@export var enemy_action_container_1 : VBoxContainer
@export var enemy_action_container_2 : VBoxContainer
@export var mercy_container : VBoxContainer
@export var spare_label : Label
@export var flee_label : Label
@export var target_sprite : Sprite2D
@export var target_choice_sprite : AnimatedSprite2D
@export var dealing_damage_timer : Timer
@export var after_dealing_damage_timer : Timer


const SND_CHOOSE : AudioStream = preload("uid://suyat3ua5s23")
const SND_CONFIRM : AudioStream = preload("uid://bxw3hsmxibamf")


# 选择索引：select 同时被敌人选择与部分流程共用；action_select/item_select/mercy_select 是各子菜单的选中项；action_pos/item_pos 表示左右列（1/2）。
var select : int = 0
var action_pos : int = 1
var action_select : int = 0
var item_page : int = 1
var item_pos : int = 1
var item_select : int = 0
var mercy_select : int = 1
var attack_accuracy : float = 0
var _skip : bool = false
var _target_dir : int = 1
var _attack_state : int = 1
var can_spare : bool = false
var _slot : String = ""
var _action_slot : String = ""
var _item_slot : String = ""
# 流程标记：_turn_dialog/_turn_start 保证对应回调只触发一次；_skip 传给 TextTyper 强制快进；_attack_state 记录攻击阶段。
var _turn_dialog : bool = false
var _turn_start : bool = false


# 每帧调用各个输入/显示处理函数（display_dialog、enemy_choice、fight_aim、fight_anim、enemy_action_choice、item_choice、mercy_choice、turn_process）。
func _process(_delta: float) -> void:
	display_dialog()
	enemy_choice()
	fight_aim()
	fight_anim()
	enemy_action_choice()
	item_choice()
	mercy_choice()
	turn_process(_delta)


# 回合驱动：EnemyDialog 时只触发一次当前回合的 turn_dialog()；EnemyTurn 时只触发一次 turn_start() 并每帧调用 turn_process()，同时允许玩家灵魂移动；其他状态禁止移动。
func turn_process(_delta: float) -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if battle.is_empty() or player.is_empty() or arena.is_empty() :
		return
	# EnemyDialog：把灵魂放回竞技场中心，并触发本回合的 turn_dialog（用 _turn_dialog 防止重复）。
	if BattleData.get_button_state() == "EnemyDialog" :
		if !_turn_dialog :
			_turn_dialog = true
			player[0].global_position = arena[0].global_position
			battle[0].turns[battle[0].turn_index].turn_dialog()
	else:
		_turn_dialog = false
	# EnemyTurn：用 _turn_start 保证 turn_start() 只调一次，之后每帧驱动回合逻辑并允许状态机控制玩家移动。
	if BattleData.get_button_state() == "EnemyTurn" :
		if !_turn_start :
			_turn_start = true
			player[0].global_position = arena[0].global_position
			player[0].can_move = true
			battle[0].turns[battle[0].turn_index].turn_start()
		battle[0].turns[battle[0].turn_index].turn_process(_delta)
	else:
		_turn_start = false
		player[0].can_move = false


# 遍历所有敌人，只要有一个 can_spare 就把 spare_label 设为黄色，否则设为白色。
func load_mercy() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	can_spare = false
	for i in battle[0].enemies.size() :
		if battle[0].enemies[i].can_spare :
			can_spare = true
			break
	if can_spare :
		spare_label.label_settings.font_color = Color(1.0, 1.0, 0.0, 1.0)
	else:
		spare_label.label_settings.font_color = Color(1.0, 1.0, 1.0, 1.0)


# MercyChoice 状态下的输入处理：显示饶恕面板，灵魂跟随 SPARE/FLEE 标签；can_flee 时允许切到 FLEE；confirm 进入 Dialog 并调用 after_choosing_spare/flee，cancel 返回 Button。
func mercy_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() or player.is_empty() :
		return
	if BattleData.get_button_state() == "MercyChoice" :
		mercy_control.visible = true
		if mercy_select == 1 :
			player[0].global_position = spare_label.get_child(0).\
			global_position
		else:
			player[0].global_position = flee_label.get_child(0).\
			global_position
		if battle[0].can_flee :
			flee_label.visible = true
			if Input.is_action_just_pressed("up") :
				mercy_select -= 1
				if mercy_select < 1 :
					mercy_select = 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
			elif Input.is_action_just_pressed("down") :
				mercy_select += 1
				if mercy_select > 2 :
					mercy_select = 2
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
		else:
			flee_label.visible = false
		if Input.is_action_just_pressed("confirm") :
			_skip = false
			BattleData.set_button_state("Dialog")
			if mercy_select == 1 :
				battle[0].after_choosing_spare(can_spare)
			else:
				battle[0].after_choosing_flee()
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
		elif Input.is_action_just_pressed("cancel") :
			BattleData.set_button_state("Button")
	else:
		mercy_control.visible = false


# ItemChoice 状态下的输入处理：读取当前物品槽文字，处理 2x2 布局的上下左右与翻页，confirm 把物品槽传给 battle.item_dialog()；灵魂跟随当前 Label 下的 Marker2D。
func item_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() or player.is_empty() :
		return
	if BattleData.get_button_state() == "ItemChoice" :
		# 只有物品栏有容量时才显示物品面板；否则后面会把 _item_slot 置空。
		if GameData.player_inventory_capacity > 0 :
			item_control.visible = true
			# 这里必须用 item_pos 判断当前在左列还是右列；原先误用了 action_pos，
			# 会导致光标在右列时实际仍取左列的物品名。
			if item_pos == 1 :
				if is_instance_valid(item_container_1.get_child(item_select + (item_page - 1) * 4)) :
					_item_slot = item_container_1.get_child(item_select + (item_page - 1) * 4).text.trim_prefix("* ")
			else:
				if is_instance_valid(item_container_2.get_child(item_select + (item_page - 1) * 4)) :
					_item_slot = item_container_2.get_child(item_select + (item_page - 1) * 4).text.trim_prefix("* ")
		else:
			_item_slot = ""
		item_page_label.text = "Page " + str(item_page)
		# 方向键在 2x2 物品网格中移动：左方向反向并可回退/翻页，右方向正向并在跨列时推进 item_select 或翻页。
		# 上下方向改变 item_select，受当前列的子节点数量限制。
		# confirm：把当前 Label 文本对应的物品名传给战斗层，并切到 Dialog 状态；cancel 返回主菜单。
		if Input.is_action_just_pressed("left") :
			if item_pos == 1 and item_select == 0 and item_page > 1:
				item_page -= 1
				item_pos = 2
				item_select = 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
			else:
				item_pos -= 1
				if item_pos < 1 :
					if item_select > 0 :
						item_select -= 1
						item_pos = 2
						GlobalSoundPlayer.play_sound(SND_CHOOSE)
					else:
						item_pos = 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("right") :
			if item_pos == 2 and item_select == 1 and\
				GameData.player_inventory_capacity > 4 and\
				item_page < GameData.player_inventory_capacity / 4 :
				item_page += 1
				item_pos = 1
				item_select = 0
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
			else:
				if item_container_2.get_child_count() > 0 :
					item_pos += 1
				if item_select > item_container_2.get_child_count() - 1 :
					item_pos = 1
				if item_pos > 2 :
					item_select += 1
					if item_select > item_container_1.get_child_count() - 1 :
						item_pos = 2
						item_select = item_container_1.get_child_count() - 1
					elif item_container_1.get_child_count() > 0 :
						item_pos = 1
						GlobalSoundPlayer.play_sound(SND_CHOOSE)
				elif item_container_1.get_child_count() > 0:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("up") :
			item_select -= 1
			if item_select < 0 :
				item_select = 0
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down") :
			item_select += 1
			if item_pos == 1 :
				if item_select > item_container_1.get_child_count() - 1 :
					item_select = item_container_1.get_child_count() - 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
			else:
				if item_select > item_container_2.get_child_count() - 1 :
					item_select = item_container_2.get_child_count() - 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("confirm") :
			_skip = false
			BattleData.set_button_state("Dialog")
			battle[0].item_dialog(_item_slot)
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
		elif Input.is_action_just_pressed("cancel") :
			BattleData.set_button_state("Button")
		# 把灵魂光标移到当前物品 Label 下的 Marker2D；容器为空时退回默认坐标 (72,286)。
		if item_container_1.get_child_count() > 0 :
			if item_pos == 1 :
				player[0].global_position.x =\
				item_container_1.get_child(item_select)\
				.get_child(0).global_position.x
				player[0].global_position.y =\
				item_container_1.get_child(item_select)\
				.get_child(0).global_position.y
			else:
				player[0].global_position.x =\
				item_container_2.get_child(item_select)\
				.get_child(0).global_position.x
				player[0].global_position.y =\
				item_container_2.get_child(item_select)\
				.get_child(0).global_position.y
		else:
			player[0].global_position = Vector2(72.0, 286.0)
	else:
		item_control.visible = false


# 清空两个物品容器并重建第一页（最多 4 个）物品 Label：偶数索引放第一列、奇数索引放第二列，每个 Label 下挂一个 Marker2D 作为灵魂定位点。
func item_load() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	item_page = 1
	item_pos = 1
	item_select = 0
	var num_1 : int = item_container_1.get_child_count()
	for i in num_1 :
		item_container_1.get_child(0).queue_free()
		item_container_1.remove_child(item_container_1.get_child(0))
	var num_2 : int = item_container_2.get_child_count()
	for i in num_2 :
		item_container_2.get_child(0).queue_free()
		item_container_2.remove_child(item_container_2.get_child(0))
	if is_instance_valid(item_container_1) and\
		is_instance_valid(item_container_2) :
			for i in min(GameData.player_inventory_capacity, 4) :
				if i >= item_container_1.get_child_count() :
					if i % 2 == 0 :
						var item : Label = Label.new()
						item.label_settings = LabelSettings.new()
						item.text = "* " + GameData.player_inventory[i]._get_display_name()
						item.label_settings.font = preload("uid://ciklsallmr5fv")
						item.label_settings.font_size = 27
						item_container_1.add_child(item)
						var marker : Marker2D = Marker2D.new()
						item.add_child(marker)
						marker.position = Vector2(-28.0, 17.0)
				else:
					if i % 2 == 0 :
						item_container_1.get_child(i).text = "* " +\
							GameData.player_inventory[i + (item_page - 1) * 4]\
							._get_display_name()
				if i >= item_container_2.get_child_count() :
					if i % 2 != 0 :
						var item : Label = Label.new()
						item.label_settings = LabelSettings.new()
						item.text = "* " + GameData.player_inventory[i]._get_display_name()
						item.label_settings.font = preload("uid://ciklsallmr5fv")
						item.label_settings.font_size = 27
						item_container_2.add_child(item)
						var marker : Marker2D = Marker2D.new()
						item.add_child(marker)
						marker.position = Vector2(-28.0, 17.0)
				else:
					if i % 2 != 0 :
						item_container_2.get_child(i).text = "* " +\
							GameData.player_inventory[i + (item_page - 1) * 4]\
							._get_display_name()


# ActChoice 状态下的输入处理：在两个行动容器间移动，confirm 从选中的 Label 文本去掉前缀后写入 _action_slot 并调用 battle.enemy_action_dialog()；cancel 返回 EnemyChoice 并清空行动列表。
func enemy_action_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() or player.is_empty() :
		return
	if enemy_action_container_1.get_child_count() == 0 :
		action_select = 0
		action_pos = 1
	if BattleData.get_button_state() == "ActChoice" :
		enemy_action_control.visible = true
		if enemy_action_container_1.get_child_count() > 0:
			if action_pos == 1 :
				player[0].global_position.x =\
				enemy_action_container_1.get_child(action_select)\
				.get_child(0).global_position.x
				player[0].global_position.y =\
				enemy_action_container_1.get_child(action_select)\
				.get_child(0).global_position.y
			else:
				player[0].global_position.x =\
				enemy_action_container_2.get_child(action_select)\
				.get_child(0).global_position.x
				player[0].global_position.y =\
				enemy_action_container_2.get_child(action_select)\
				.get_child(0).global_position.y
		else:
			player[0].global_position = Vector2(72.0, 286.0)
		if Input.is_action_just_pressed("left") :
			action_pos -= 1
			if action_pos < 1 :
				if action_select > 0 :
					action_select -= 1
					action_pos = 2
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
				else:
					action_pos = 1
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("right") :
			if enemy_action_container_2.get_child_count() > 0:
				action_pos += 1
			if action_select > enemy_action_container_2.get_child_count() - 1 :
				action_pos = 1
			if action_pos > 2 :
				action_select += 1
				if action_select > enemy_action_container_1.get_child_count() - 1 :
					action_pos = 2
					action_select = enemy_action_container_1.get_child_count() - 1
				elif enemy_action_container_1.get_child_count() > 0:
					action_pos = 1
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
			elif enemy_action_container_1.get_child_count() > 0:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
				
		elif Input.is_action_just_pressed("up") :
			action_select -= 1
			if action_select < 0 :
				action_select = 0
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down") :
			action_select += 1
			if action_pos == 1 :
				if action_select > enemy_action_container_1.get_child_count() - 1 :
					action_select = enemy_action_container_1.get_child_count() - 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
			else:
				if action_select > enemy_action_container_2.get_child_count() - 1 :
					action_select = enemy_action_container_2.get_child_count() - 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("confirm"):
			# 确认行动：按当前列取出 Label 文本并去掉 "* " 前缀，写入 _action_slot。
			if action_pos == 1 :
				if is_instance_valid(enemy_action_container_1.get_child(action_select)) :
					_action_slot = enemy_action_container_1.get_child(action_select).text.trim_prefix("* ")
			else:
				if is_instance_valid(enemy_action_container_2.get_child(action_select)) :
					_action_slot = enemy_action_container_2.get_child(action_select).text.trim_prefix("* ")
			_skip = false
			BattleData.set_button_state("Dialog")
			battle[0].enemy_action_dialog(_action_slot)
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
			var num_1 : int = enemy_action_container_1.get_child_count()
			for i in num_1 :
				enemy_action_container_1.get_child(0).queue_free()
				enemy_action_container_1.remove_child(enemy_action_container_1.get_child(0))
			var num_2 : int = enemy_action_container_2.get_child_count()
			for i in num_2 :
				enemy_action_container_2.get_child(0).queue_free()
				enemy_action_container_2.remove_child(enemy_action_container_2.get_child(0))
		elif Input.is_action_just_pressed("cancel"):
			action_select = 0
			action_pos = 1
			enemy_control.visible = true 
			BattleData.set_button_state("EnemyChoice")
			var num_1 : int = enemy_action_container_1.get_child_count()
			for i in num_1 :
				enemy_action_container_1.get_child(0).queue_free()
				enemy_action_container_1.remove_child(enemy_action_container_1.get_child(0))
			var num_2 : int = enemy_action_container_2.get_child_count()
			for i in num_2 :
				enemy_action_container_2.get_child(0).queue_free()
				enemy_action_container_2.remove_child(enemy_action_container_2.get_child(0))
	else:
		enemy_action_control.visible = false


# 按当前选中的敌人（menu.select）读取其 enemy_action 列表，动态生成或更新两列行动 Label，并给每个 Label 挂 Marker2D。
func enemy_action_label() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	if !battle[0].enemies.is_empty() :
		if is_instance_valid(battle[0].enemies[select]) and\
			is_instance_valid(enemy_action_container_1) and\
			is_instance_valid(enemy_action_container_2) :
				for i in battle[0].get_enemy_action_array_size(select) :
					if i >= enemy_action_container_1.get_child_count() :
						if i % 2 == 0 :
							var enemy_action : Label = Label.new()
							enemy_action.text = "* " + battle[0].get_enemy_action(select, i)
							enemy_action.label_settings = LabelSettings.new()
							enemy_action.label_settings.font = preload("uid://ciklsallmr5fv")
							enemy_action.label_settings.font_size = 27
							enemy_action_container_1.add_child(enemy_action)
							var marker : Marker2D = Marker2D.new()
							enemy_action.add_child(marker)
							marker.position = Vector2(-28.0, 17.0)
					else:
						if i % 2 == 0 :
							enemy_action_container_1.get_child(i).text = "* " + battle[0].get_enemy_action(select, i)
					if i >= enemy_action_container_2.get_child_count() :
						if i % 2 != 0 :
							var enemy_action : Label = Label.new()
							enemy_action.text = "* " + battle[0].get_enemy_action(select, i)
							enemy_action.label_settings = LabelSettings.new()
							enemy_action.label_settings.font = preload("uid://ciklsallmr5fv")
							enemy_action.label_settings.font_size = 27
							enemy_action_container_2.add_child(enemy_action)
							var marker : Marker2D = Marker2D.new()
							enemy_action.add_child(marker)
							marker.position = Vector2(-28.0, 17.0)
					else:
						if i % 2 != 0 :
							enemy_action_container_2.get_child(i).text = "* " + battle[0].get_enemy_action(select, i)


# 实例化斩击场景到 fight_anim_control 下，播放动画并设置位置与角度，返回该节点供战斗脚本引用。
func new_slice_animation(pos : Vector2 = Vector2(0.0, 0.0), \
	angle : float = 0.0) -> Variant:
	var slice_sprite : AnimatedSprite2D = \
		preload("res://Scenes/Battle/Slice/battle_slice_sprite.tscn").\
		instantiate()
	fight_anim_control.add_child(slice_sprite)
	slice_sprite.play_animation()
	slice_sprite.position = pos
	slice_sprite.rotation_degrees = angle
	return slice_sprite


# 每次瞄准界面隐藏时逐渐让目标精灵变透明、x 缩放变小，并停止/隐藏目标选择精灵。
func attack_reset() -> void:
	target_sprite.modulate.a -= 0.04
	target_sprite.scale.x -= 0.03
	target_choice_sprite.visible = false
	target_choice_sprite.stop()
	target_choice_sprite.frame = 0


# FightAim 状态初始化：把玩家灵魂藏到屏幕外、目标精灵对齐竞技场、随机选择从左侧(1)或右侧(2)接近、显示动画控件并切到 FightAnim。
func fight_aim() -> void:
	if BattleData.button_state == "FightAim" :
		_attack_state = 1
		var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
		if !player.is_empty() :
			player[0].position = Vector2(-999.0, -999.0)
		var arena : Array = get_tree().get_nodes_in_group("BattleArena")
		if !arena.is_empty() :
			target_sprite.position = arena[0].position
		fight_anim_control.visible = true
		target_choice_sprite.visible = true
		_target_dir = randi_range(1, 2)
		target_sprite.modulate.a = 1
		target_sprite.scale.x = 1
		match _target_dir:
			1:
				target_choice_sprite.position = Vector2(\
					arena[0].position.x-283, arena[0].position.y)
			2:
				target_choice_sprite.position = Vector2(\
					arena[0].position.x+283, arena[0].position.y)
		BattleData.button_state = "FightAnim"


# FightAnim 状态：_attack_state=1 时移动目标选择条并等待 confirm；confirm 后启动两个计时器、播放动画，并按判定条相对起点的位移 / 283 计算 attack_accuracy（起点为 0、中心为 1、越过中心继续增大且未 clamp）；_attack_state=2 每帧调用 is_attacking()；_attack_state=3 重置目标并退出选择。
func fight_anim() -> void:
	if BattleData.button_state == "FightAnim" :
		var battle : Array = get_tree().get_nodes_in_group("Battle")
		var arena : Array = get_tree().get_nodes_in_group("BattleArena")
		# 移动阶段：判定条每帧左右移动 6 像素，越过竞技场另一侧时结束瞄准并通知战斗层未命中（-1）。
		if _attack_state == 1 and !arena.is_empty() and !battle.is_empty() :
			if !arena.is_empty() :
				match _target_dir :
					1:
						target_choice_sprite.position.x += 6
						if target_choice_sprite.position.x > arena[0].position.x\
						+ 283 + 5:
							_attack_state = 3
							_skip = false
							battle[0].after_dealing_damage(-1)
					2:
						target_choice_sprite.position.x -= 6
						if target_choice_sprite.position.x < arena[0].position.x\
						- 283 - 5:
							_attack_state = 3
							_skip = false
							battle[0].after_dealing_damage(-1)
			# 玩家按下 confirm：切换 _attack_state、启动伤害弹窗计时器与结算计时器、播放判定动画，并在离中心 10 像素内吸附；命中率按判定条相对起点的位移 / 283 计算（起点 0、中心 1、越过中心后继续增大）。
			if Input.is_action_just_pressed("confirm") :
				_attack_state = 2
				dealing_damage_timer.start()
				after_dealing_damage_timer.start()
				target_choice_sprite.play()
				battle[0].is_about_to_attack()
				if target_choice_sprite.position.x > arena[0].position.x - 10.0\
					and\
					target_choice_sprite.position.x < arena[0].position.x + 10.0 :
					target_choice_sprite.position.x = arena[0].position.x
				match _target_dir :
					1:
						attack_accuracy = (\
							target_choice_sprite.position.x - arena[0].position.x + 283.0
						) / 283.0
					2:
						attack_accuracy = (\
							abs(target_choice_sprite.position.x - arena[0].position.x - 283.0)
						) / 283.0
				
		elif _attack_state == 2 :
			battle[0].is_attacking()
		elif _attack_state == 3 :
			attack_reset()
			select = 0
	elif BattleData.button_state != "FightAim" :
		attack_reset()
	if BattleData.button_state != "FightAim" and\
		BattleData.button_state != "FightAnim" and\
		BattleData.button_state != "EnemyChoice" and\
		BattleData.button_state != "ActChoice" and\
		BattleData.button_state != "Dialog" and\
		BattleData.button_state != "EnemyDialog":
		select = 0


# 创建/更新敌人名称与血条，并在 EnemyChoice 状态处理敌人选择器与 confirm：把敌人名写入 _slot，再按主按钮 select 进入 FightAim 或 ActChoice。已存在条目的血条在主按钮选中 FIGHT（select==1）时显示、否则隐藏；首次创建时血条直接生成并可见。
func enemy_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	# 同步敌人列表：为每个敌人补建或更新 Label、血条（底层红色底条 + 上层绿色当前血量条）。
	for i : int in battle[0].enemies.size() :
		if is_instance_valid(battle[0].enemies[i]) and is_instance_valid(enemy_container) :
			if i >= enemy_container.get_child_count() :
				var enemy : Label = Label.new()
				enemy.text = "* " + battle[0].enemies[i].enemy_name
				enemy.label_settings = LabelSettings.new()
				enemy.label_settings.font = preload("uid://ciklsallmr5fv")
				enemy.label_settings.font_size = 27
				enemy_container.add_child(enemy)
				var enemy_font = enemy.label_settings.font
				var enemy_font_size = enemy.label_settings.font_size
				var enemy_text_size = enemy_font.get_string_size(enemy.text,\
					HORIZONTAL_ALIGNMENT_LEFT, -1, enemy_font_size)
				var marker : Marker2D = Marker2D.new()
				enemy.add_child(marker)
				marker.position = Vector2(-28.0, 17.0)
				var bottom_hp : BattleEnemyHp = preload("uid://c06ycnwkq0gc2").instantiate()
				enemy.add_child(bottom_hp)
				bottom_hp.modulate = Color(1.0, 0.0, 0.0, 1.0)
				bottom_hp.size = Vector2(101, 17.0)
				var top_hp : BattleEnemyHp = preload("uid://c06ycnwkq0gc2").instantiate()
				enemy.add_child(top_hp)
				top_hp.modulate = Color(0.0, 1.0, 0.0, 1.0)
				top_hp.size = Vector2(\
					float(battle[0].enemies[i].enemy_hp /\
					battle[0].enemies[i].enemy_maxhp * 100.0)\
					* 1.01, 17.0)
				if enemy_container.get_child(i).text.length() > 8 :
					bottom_hp.position = Vector2(57.0 + enemy_text_size.x, 11.0)
					top_hp.position = Vector2(57.0 + enemy_text_size.x, 11.0)
				else:
					bottom_hp.position = Vector2(200, 11.0)
					top_hp.position = Vector2(200, 11.0)
			else:
				enemy_container.get_child(i).text = "* " + battle[0].enemies[i].enemy_name
				if battle[0].get_button_select() == 1 :
					if is_instance_valid(enemy_container.get_child(i).get_child(1)) :
						enemy_container.get_child(i).get_child(1).visible = true
					if is_instance_valid(enemy_container.get_child(i).get_child(2)) :
						enemy_container.get_child(i).get_child(2).visible = true
					var enemy_font = enemy_container.get_child(i).label_settings.font
					var enemy_font_size = enemy_container.get_child(i).label_settings.font_size
					var enemy_text_size = enemy_font.get_string_size(\
						enemy_container.get_child(i).text,\
						HORIZONTAL_ALIGNMENT_LEFT, -1, enemy_font_size)
					if enemy_container.get_child(i).text.length() > 8 :
						enemy_container.get_child(i).get_child(1).position = Vector2(57.0 + enemy_text_size.x, 11.0)
						enemy_container.get_child(i).get_child(2).position = Vector2(57.0 + enemy_text_size.x, 11.0)
					else:
						enemy_container.get_child(i).get_child(1).position = Vector2(200, 11.0)
						enemy_container.get_child(i).get_child(2).position = Vector2(200, 11.0)
					enemy_container.get_child(i).get_child(1).size = Vector2(101.0, 17.0)
					enemy_container.get_child(i).get_child(2).size = Vector2(\
						float(battle[0].enemies[i].enemy_hp /\
						battle[0].enemies[i].enemy_maxhp * 100.0)\
						* 1.01, 17.0)
				else:
					if is_instance_valid(enemy_container.get_child(i).get_child(1)) :
						enemy_container.get_child(i).get_child(1).visible = false
					if is_instance_valid(enemy_container.get_child(i).get_child(2)) :
						enemy_container.get_child(i).get_child(2).visible = false
		
	# 只有 EnemyChoice 状态才处理敌人选择器的移动、取消与确认。
	if BattleData.button_state == "EnemyChoice" :
		enemy_control.visible = true
		var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
		if !player.is_empty() :
			if enemy_container.get_child_count() > 0 :
				if is_instance_valid(enemy_container.get_child(select)) :
					player[0].global_position = enemy_container.get_child(select)\
						.get_child(0)\
						.global_position
			else:
				player[0].global_position = Vector2(72.0, 286.0)
		if Input.is_action_just_pressed("up"):
			select -= 1
			if select < 0 :
				select = 0
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down"):
			select += 1
			if select > enemy_container.get_child_count() - 1 :
				select = enemy_container.get_child_count() - 1
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("cancel"):
			select = 0
			BattleData.button_state = "Button"
		elif Input.is_action_just_pressed("confirm"):
			if !battle[0].enemies.is_empty() :
				if is_instance_valid(battle[0].enemies[select]) :
					_slot = battle[0].enemies[select].enemy_name.trim_prefix("* ")
			var battle_button : Array = get_tree().get_nodes_in_group("BattleButton")
			if !battle_button.is_empty() :
				match battle_button[0].select :
					1:
						BattleData.button_state = "FightAim"
					2:
						BattleData.button_state = "ActChoice"
						enemy_action_label()
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
	else:
		enemy_control.visible = false
				


# BattleData 为 Dialog 时把玩家藏到屏幕外；为 Button 时通过 text_type 显示当前战斗的 display_name（前缀 [can_end=0] 禁止确认结束）；其他状态清空并隐藏打字机。
func display_dialog() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() :
		return
	if BattleData.button_state == "Dialog" :
		_skip = false
		player[0].position = Vector2(-999, -999)
	if BattleData.button_state == "Button" :
		if !text_type.typer_text :
			text_type.visible = true
			text_type.restart("[can_end=0]" + battle[0].display_name)
			text_type._skip = _skip
	else:
		text_type.restart("")
		text_type.visible = false


# DealingDamageTimer 超时：调用当前战斗的 damage_popup() 显示伤害弹窗。
func _on_dealing_damage_timer_timeout() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	battle[0].damage_popup()


# AfterDealingDamageTimer 超时：把 _attack_state 置为 2，调用 battle.after_dealing_damage(1) 并清除 _skip 标志。
func _on_after_dealing_damage_timer_timeout() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	_attack_state = 2
	if battle.is_empty() :
		return
	battle[0].after_dealing_damage(1)
	_skip = false
