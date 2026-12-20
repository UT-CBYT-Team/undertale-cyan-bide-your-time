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
# 判定条移动速度（像素/秒），保证不同帧率下节奏一致（60 FPS 时等同原来的每帧 6 像素）。
const ATTACK_BAR_SPEED : float = 360.0
const ATTACK_BAR_HALF_WIDTH : float = 283.0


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
var _attack_reset_done : bool = false
var can_spare : bool = false
var _slot : String = ""
var _action_slot : String = ""
var _item_slot : String = ""
# 行动与物品网格的线性光标（0..3，按行优先：左上、右上、左下、右下）。
var _action_cursor : int = 0
var _item_cursor : int = 0
# 当前战斗中有效物品所在的真实槽位（允许物品栏存在空洞）。
var _item_slots : Array[int] = []
# 流程标记：_turn_dialog/_turn_start 保证对应回调只触发一次；_skip 传给 TextTyper 强制快进；_attack_state 记录攻击阶段。
var _turn_dialog : bool = false
var _turn_start : bool = false
# 状态进入帧跟踪：刚切换到新战斗子状态的那一帧忽略输入，避免一次 confirm 被多个处理器级联消费。
var _tracked_state : String = ""
var _state_entered_frame : int = -1


# 每帧调用各个输入/显示处理函数（display_dialog、enemy_choice、fight_aim、fight_anim、enemy_action_choice、item_choice、mercy_choice、turn_process）；每个处理器后同步状态进入帧。
func _process(delta: float) -> void:
	_sync_state_tracking()
	display_dialog()
	_sync_state_tracking()
	enemy_choice()
	_sync_state_tracking()
	fight_aim()
	_sync_state_tracking()
	fight_anim(delta)
	_sync_state_tracking()
	enemy_action_choice()
	_sync_state_tracking()
	item_choice()
	_sync_state_tracking()
	mercy_choice()
	_sync_state_tracking()
	turn_process(delta)


# 检测 BattleData.button_state 变化并记录进入帧。
func _sync_state_tracking() -> void:
	var current : String = BattleData.get_button_state()
	if current != _tracked_state :
		_tracked_state = current
		_state_entered_frame = Engine.get_process_frames()


# 当前帧是否刚进入新状态（该帧忽略子菜单输入）。
func _state_input_locked() -> bool:
	return Engine.get_process_frames() == _state_entered_frame


# 回合驱动：EnemyDialog 时只触发一次当前回合的 turn_dialog()；EnemyTurn 时只触发一次 turn_start() 并每帧调用 turn_process()，同时允许玩家灵魂移动；其他状态禁止移动。
func turn_process(_delta: float) -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	var arena : Array = get_tree().get_nodes_in_group("BattleArena")
	if battle.is_empty() or player.is_empty() or arena.is_empty() :
		return
	if !is_instance_valid(battle[0]) or !is_instance_valid(player[0]) or !is_instance_valid(arena[0]) :
		return
	var turns : Array = battle[0].turns
	if turns.is_empty() :
		return
	var turn_index : int = clampi(battle[0].turn_index, 0, turns.size() - 1)
	var current_turn = turns[turn_index]
	if !is_instance_valid(current_turn) :
		return
	var state : String = BattleData.get_button_state()
	# EnemyDialog：把灵魂放回竞技场中心，并触发本回合的 turn_dialog（用 _turn_dialog 防止重复）。
	if state == "EnemyDialog" :
		if !_turn_dialog :
			_turn_dialog = true
			player[0].global_position = arena[0].global_position
			current_turn.turn_dialog()
	else:
		_turn_dialog = false
	# EnemyTurn：用 _turn_start 保证 turn_start() 只调一次，之后每帧驱动回合逻辑并允许状态机控制玩家移动。
	if state == "EnemyTurn" :
		if !_turn_start :
			_turn_start = true
			player[0].global_position = arena[0].global_position
			player[0].can_move = true
			current_turn.turn_start()
		current_turn.turn_process(_delta)
	else:
		_turn_start = false
		player[0].can_move = false


# 遍历所有敌人，只要有一个 can_spare 就把 spare_label 设为黄色，否则设为白色。
func load_mercy() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() or !is_instance_valid(battle[0]) :
		return
	can_spare = false
	for i : int in battle[0].enemies.size() :
		if is_instance_valid(battle[0].enemies[i]) and battle[0].enemies[i].can_spare :
			can_spare = true
			break
	if is_instance_valid(spare_label) and spare_label.label_settings != null :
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
	if !is_instance_valid(battle[0]) or !is_instance_valid(player[0]) :
		return
	if BattleData.get_button_state() == "MercyChoice" :
		mercy_control.visible = true
		if _state_input_locked() :
			return
		if mercy_select == 1 :
			if spare_label.get_child_count() > 0 :
				player[0].global_position = spare_label.get_child(0).global_position
		else:
			if flee_label.get_child_count() > 0 :
				player[0].global_position = flee_label.get_child(0).global_position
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
			mercy_select = 1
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


# 清空容器中的全部子节点（先移出树再释放，保证同一帧内重建不会看到旧子节点）。
func _clear_container(container : Node) -> void:
	if !is_instance_valid(container) :
		return
	for child in container.get_children() :
		container.remove_child(child)
		child.queue_free()


# 物品总页数：每页最多 4 个（两列各 2 行）。
func _item_total_pages() -> int:
	return maxi(1, ceili(float(_item_slots.size()) / 4.0))


# 当前页实际包含的物品数量（0..4）。
func _item_page_item_count() -> int:
	var start : int = (item_page - 1) * 4
	return clampi(_item_slots.size() - start, 0, 4)


# 按当前页重建物品 Label 网格：从有效槽位列表取物品；偶数局部索引放第一列，奇数放第二列，每个 Label 下挂一个 Marker2D 作为灵魂定位点。
func _fill_item_page() -> void:
	if !is_instance_valid(item_container_1) or !is_instance_valid(item_container_2) :
		return
	_clear_container(item_container_1)
	_clear_container(item_container_2)
	var start : int = (item_page - 1) * 4
	var count : int = _item_page_item_count()
	for local_index : int in count :
		var slot : int = _item_slots[start + local_index]
		if slot < 0 or slot >= GameData.player_inventory.size() :
			continue
		var item : BaseItem = GameData.player_inventory[slot]
		if !is_instance_valid(item) :
			continue
		var container : VBoxContainer = item_container_1 if local_index % 2 == 0 else item_container_2
		var item_label : Label = Label.new()
		item_label.label_settings = LabelSettings.new()
		item_label.text = "* " + str(item._get_display_name())
		item_label.label_settings.font = preload("uid://ciklsallmr5fv")
		item_label.label_settings.font_size = 27
		container.add_child(item_label)
		var marker : Marker2D = Marker2D.new()
		item_label.add_child(marker)
		marker.position = Vector2(-28.0, 17.0)


# ItemChoice 状态下的输入处理：按 2x2 网格和分页浏览物品，confirm 把当前槽位的物品名传给 battle.item_dialog()，cancel 返回主菜单。
func item_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() or player.is_empty() :
		return
	if !is_instance_valid(battle[0]) or !is_instance_valid(player[0]) :
		return
	if BattleData.get_button_state() == "ItemChoice" :
		if _item_slots.is_empty() :
			item_control.visible = false
			if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("cancel") :
				BattleData.set_button_state("Button")
			return
		item_control.visible = true
		if _state_input_locked() :
			return
		var total_pages : int = _item_total_pages()
		item_page = clampi(item_page, 1, total_pages)
		var count : int = _item_page_item_count()
		if count <= 0 :
			item_control.visible = false
			if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("cancel") :
				BattleData.set_button_state("Button")
			return
		_item_cursor = clampi(_item_cursor, 0, count - 1)
		item_pos = _item_cursor % 2 + 1
		item_select = _item_cursor >> 1
		item_page_label.text = "Page " + str(item_page)

		var cursor_col : int = _item_cursor % 2
		if Input.is_action_just_pressed("left") :
			# 水平移动保持所在行：仅从右列移到同行的左列；最左上角条目可回退上一页。
			if cursor_col == 1 :
				_item_cursor -= 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
			elif _item_cursor == 0 and item_page > 1 :
				item_page -= 1
				_fill_item_page()
				_item_cursor = maxi(_item_page_item_count() - 1, 0)
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("right") :
			# 水平移动保持所在行：仅从左列移到同行的右列；最后一个条目可进入下一页。
			if cursor_col == 0 and _item_cursor + 1 < count :
				_item_cursor += 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
			elif _item_cursor == count - 1 and item_page < total_pages :
				item_page += 1
				_fill_item_page()
				_item_cursor = 0
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("up") :
			if _item_cursor - 2 >= 0 :
				_item_cursor -= 2
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down") :
			if _item_cursor + 2 < count :
				_item_cursor += 2
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("confirm") :
			var slot_index : int = (item_page - 1) * 4 + _item_cursor
			if slot_index < 0 or slot_index >= _item_slots.size() :
				return
			var slot : int = _item_slots[slot_index]
			if slot < 0 or slot >= GameData.player_inventory.size() :
				return
			var item : BaseItem = GameData.player_inventory[slot]
			if !is_instance_valid(item) :
				return
			_item_slot = str(item._get_display_name())
			_skip = false
			BattleData.set_button_state("Dialog")
			battle[0].item_dialog(item)
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
			return
		elif Input.is_action_just_pressed("cancel") :
			_item_slot = ""
			BattleData.set_button_state("Button")
			return

		# 更新光标坐标：按线性光标换算列与行，映射到对应 Label 的 Marker2D。
		item_pos = _item_cursor % 2 + 1
		item_select = _item_cursor >> 1
		var container : VBoxContainer = item_container_1 if item_pos == 1 else item_container_2
		var row : int = item_select
		if row >= 0 and row < container.get_child_count() and container.get_child(row).get_child_count() > 0 :
			player[0].global_position = container.get_child(row).get_child(0).global_position
		else:
			player[0].global_position = Vector2(72.0, 286.0)
	else:
		item_control.visible = false


# 重建有效物品槽位列表、清空两个物品容器并重建第一页（最多 4 个）物品 Label。
func item_load() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() :
		return
	_item_slots.clear()
	for slot : int in GameData.player_inventory.size() :
		if is_instance_valid(GameData.player_inventory[slot]) :
			_item_slots.append(slot)
	item_page = 1
	_item_cursor = 0
	item_pos = 1
	item_select = 0
	_item_slot = ""
	_fill_item_page()


# ActChoice 状态下的输入处理：按网格浏览行动，confirm 把选中行动名写入 _action_slot 并调用 battle.enemy_action_dialog()；cancel 返回 EnemyChoice 并清空行动列表。
func enemy_action_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() or player.is_empty() :
		return
	if !is_instance_valid(battle[0]) or !is_instance_valid(player[0]) :
		return
	var action_count : int = 0
	if is_instance_valid(enemy_action_container_1) and is_instance_valid(enemy_action_container_2) :
		action_count = enemy_action_container_1.get_child_count() + enemy_action_container_2.get_child_count()
	elif is_instance_valid(enemy_action_container_1) :
		action_count = enemy_action_container_1.get_child_count()
	if BattleData.get_button_state() == "ActChoice" :
		enemy_action_control.visible = true
		if _state_input_locked() :
			return
		if action_count <= 0 :
			enemy_action_control.visible = false
			if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm") :
				BattleData.set_button_state("EnemyChoice")
			return
		_action_cursor = clampi(_action_cursor, 0, action_count - 1)
		action_pos = _action_cursor % 2 + 1
		action_select = _action_cursor >> 1
		var container : VBoxContainer = enemy_action_container_1 if action_pos == 1 else enemy_action_container_2
		if action_select >= 0 and action_select < container.get_child_count() and container.get_child(action_select).get_child_count() > 0 :
			player[0].global_position = container.get_child(action_select).get_child(0).global_position
		else:
			player[0].global_position = Vector2(72.0, 286.0)

		var action_col : int = _action_cursor % 2
		if Input.is_action_just_pressed("left") :
			# 水平移动保持所在行：仅从右列移到同行的左列。
			if action_col == 1 :
				_action_cursor -= 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("right") :
			# 水平移动保持所在行：仅从左列移到同行的右列（右侧条目存在时）。
			if action_col == 0 and _action_cursor + 1 < action_count :
				_action_cursor += 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("up") :
			if _action_cursor - 2 >= 0 :
				_action_cursor -= 2
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down") :
			if _action_cursor + 2 < action_count :
				_action_cursor += 2
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("confirm"):
			var action_name : String = ""
			if select >= 0 and select < battle[0].enemies.size() :
				action_name = battle[0].get_enemy_action(select, _action_cursor)
			if action_name.is_empty() :
				return
			_action_slot = action_name
			_skip = false
			BattleData.set_button_state("Dialog")
			battle[0].enemy_action_dialog(_action_slot)
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
			_clear_container(enemy_action_container_1)
			_clear_container(enemy_action_container_2)
			return
		elif Input.is_action_just_pressed("cancel"):
			action_select = 0
			action_pos = 1
			_action_cursor = 0
			enemy_control.visible = true
			BattleData.set_button_state("EnemyChoice")
			_clear_container(enemy_action_container_1)
			_clear_container(enemy_action_container_2)
			return

		action_pos = _action_cursor % 2 + 1
		action_select = _action_cursor >> 1
		container = enemy_action_container_1 if action_pos == 1 else enemy_action_container_2
		if action_select >= 0 and action_select < container.get_child_count() and container.get_child(action_select).get_child_count() > 0 :
			player[0].global_position = container.get_child(action_select).get_child(0).global_position
		else:
			player[0].global_position = Vector2(72.0, 286.0)
	else:
		enemy_action_control.visible = false


# 按当前选中的敌人（menu.select）读取其 enemy_action 列表，重建两列行动 Label，并给每个 Label 挂 Marker2D。
func enemy_action_label() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() or !is_instance_valid(battle[0]) :
		return
	if !is_instance_valid(enemy_action_container_1) or !is_instance_valid(enemy_action_container_2) :
		return
	_clear_container(enemy_action_container_1)
	_clear_container(enemy_action_container_2)
	if battle[0].enemies.is_empty() :
		return
	select = clampi(select, 0, battle[0].enemies.size() - 1)
	for i : int in battle[0].get_enemy_action_array_size(select) :
		var action_name : String = battle[0].get_enemy_action(select, i)
		var container : VBoxContainer = enemy_action_container_1 if i % 2 == 0 else enemy_action_container_2
		var enemy_action : Label = Label.new()
		enemy_action.text = "* " + action_name
		enemy_action.label_settings = LabelSettings.new()
		enemy_action.label_settings.font = preload("uid://ciklsallmr5fv")
		enemy_action.label_settings.font_size = 27
		container.add_child(enemy_action)
		var marker : Marker2D = Marker2D.new()
		enemy_action.add_child(marker)
		marker.position = Vector2(-28.0, 17.0)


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


# 离开瞄准/演出状态时执行一次清理：停止攻击计时器、隐藏目标精灵与选择条；重复调用不会继续累减透明度/缩放。
func attack_reset() -> void:
	if _attack_reset_done :
		return
	_attack_reset_done = true
	if is_instance_valid(dealing_damage_timer) :
		dealing_damage_timer.stop()
	if is_instance_valid(after_dealing_damage_timer) :
		after_dealing_damage_timer.stop()
	if is_instance_valid(target_sprite) :
		target_sprite.modulate.a = 0.0
		target_sprite.scale.x = 0.0
	if is_instance_valid(target_choice_sprite) :
		target_choice_sprite.visible = false
		target_choice_sprite.stop()
		target_choice_sprite.frame = 0
	if is_instance_valid(fight_anim_control) :
		fight_anim_control.visible = false


# FightAim 状态初始化：把玩家灵魂藏到屏幕外、目标精灵对齐竞技场、随机选择从左侧(1)或右侧(2)接近、显示动画控件并切到 FightAnim。
func fight_aim() -> void:
	if BattleData.button_state == "FightAim" :
		var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
		var arena : Array = get_tree().get_nodes_in_group("BattleArena")
		if arena.is_empty() or !is_instance_valid(arena[0]) :
			return
		_attack_state = 1
		_attack_reset_done = false
		if !player.is_empty() and is_instance_valid(player[0]) :
			player[0].position = Vector2(-999.0, -999.0)
		target_sprite.position = arena[0].position
		fight_anim_control.visible = true
		target_choice_sprite.visible = true
		target_sprite.modulate.a = 1.0
		target_sprite.scale.x = 1.0
		_target_dir = randi_range(1, 2)
		var offset_x : float = -ATTACK_BAR_HALF_WIDTH if _target_dir == 1 else ATTACK_BAR_HALF_WIDTH
		target_choice_sprite.position = Vector2(arena[0].position.x + offset_x, arena[0].position.y)
		BattleData.button_state = "FightAnim"


# FightAnim 状态：_attack_state=1 时按秒移动判定条并等待 confirm；越界直接判定 MISS；confirm 后启动计时器并计算命中率（越接近竞技场中心倍率越高，范围 0..1）；_attack_state=2 每帧调用 is_attacking()；_attack_state=3 清理。
func fight_anim(delta: float) -> void:
	if BattleData.button_state == "FightAnim" :
		if _state_input_locked() :
			return
		var battle : Array = get_tree().get_nodes_in_group("Battle")
		var arena : Array = get_tree().get_nodes_in_group("BattleArena")
		if _attack_state == 1 and !arena.is_empty() and !battle.is_empty() :
			if !is_instance_valid(arena[0]) or !is_instance_valid(battle[0]) :
				return
			var center_x : float = arena[0].position.x
			# 移动阶段：判定条按秒左右移动，越过竞技场另一侧时结束瞄准并通知战斗层未命中（-1）。
			if _target_dir == 1 :
				target_choice_sprite.position.x += ATTACK_BAR_SPEED * delta
				if target_choice_sprite.position.x > center_x + ATTACK_BAR_HALF_WIDTH + 5.0 :
					_attack_state = 3
					_skip = false
					battle[0].after_dealing_damage(-1)
			else:
				target_choice_sprite.position.x -= ATTACK_BAR_SPEED * delta
				if target_choice_sprite.position.x < center_x - ATTACK_BAR_HALF_WIDTH - 5.0 :
					_attack_state = 3
					_skip = false
					battle[0].after_dealing_damage(-1)
			# 玩家按下 confirm：只有在还未 MISS 时生效；启动两个计时器、播放判定动画，并在离中心 10 像素内吸附。
			if _attack_state == 1 and Input.is_action_just_pressed("confirm") :
				_attack_state = 2
				dealing_damage_timer.start()
				after_dealing_damage_timer.start()
				target_choice_sprite.play()
				battle[0].is_about_to_attack()
				if target_choice_sprite.position.x > center_x - 10.0 \
					and target_choice_sprite.position.x < center_x + 10.0 :
					target_choice_sprite.position.x = center_x
				attack_accuracy = clampf(
					1.0 - absf(target_choice_sprite.position.x - center_x) / ATTACK_BAR_HALF_WIDTH,
					0.0, 1.0
				)
		elif _attack_state == 2 :
			if !battle.is_empty() and is_instance_valid(battle[0]) :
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


# 计算敌人血条比例；最大生命为 0 时返回 0，避免除零。
func _enemy_hp_ratio(enemy : BattleEnemy) -> float:
	if !is_instance_valid(enemy) or enemy.enemy_maxhp <= 0.0 :
		return 0.0
	return clampf(enemy.enemy_hp / enemy.enemy_maxhp, 0.0, 1.0)


# 创建/更新敌人名称与血条，并在 EnemyChoice 状态处理敌人选择器与 confirm：把敌人名写入 _slot，再按主按钮 select 进入 FightAim 或 ActChoice。已存在条目的血条在主按钮选中 FIGHT（select==1）时显示、否则隐藏；首次创建时血条直接生成并可见。
func enemy_choice() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() or !is_instance_valid(battle[0]) :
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
				top_hp.size = Vector2(_enemy_hp_ratio(battle[0].enemies[i]) * 100.0 * 1.01, 17.0)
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
						_enemy_hp_ratio(battle[0].enemies[i]) * 100.0 * 1.01, 17.0)
				else:
					if is_instance_valid(enemy_container.get_child(i).get_child(1)) :
						enemy_container.get_child(i).get_child(1).visible = false
					if is_instance_valid(enemy_container.get_child(i).get_child(2)) :
						enemy_container.get_child(i).get_child(2).visible = false

	# 只有 EnemyChoice 状态才处理敌人选择器的移动、取消与确认。
	if BattleData.button_state == "EnemyChoice" :
		enemy_control.visible = true
		var enemy_count : int = enemy_container.get_child_count() if is_instance_valid(enemy_container) else 0
		if enemy_count > 0 :
			select = clampi(select, 0, enemy_count - 1)
		else:
			select = 0
		var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
		if !player.is_empty() and is_instance_valid(player[0]) :
			if enemy_count > 0 and is_instance_valid(enemy_container.get_child(select)) \
				and enemy_container.get_child(select).get_child_count() > 0 :
				player[0].global_position = enemy_container.get_child(select).get_child(0).global_position
			else:
				player[0].global_position = Vector2(72.0, 286.0)
		if _state_input_locked() :
			return
		if Input.is_action_just_pressed("up"):
			select -= 1
			if select < 0 :
				select = 0
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down"):
			select += 1
			if select > enemy_count - 1 :
				select = maxi(enemy_count - 1, 0)
			else:
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("cancel"):
			select = 0
			BattleData.button_state = "Button"
		elif Input.is_action_just_pressed("confirm"):
			if !battle[0].enemies.is_empty() and select >= 0 and select < battle[0].enemies.size() :
				if is_instance_valid(battle[0].enemies[select]) :
					_slot = battle[0].enemies[select].enemy_name.trim_prefix("* ")
			var battle_button : Array = get_tree().get_nodes_in_group("BattleButton")
			if !battle_button.is_empty() :
				match battle_button[0].select :
					1:
						BattleData.button_state = "FightAim"
					2:
						_action_cursor = 0
						action_select = 0
						action_pos = 1
						_action_slot = ""
						enemy_action_label()
						BattleData.button_state = "ActChoice"
			GlobalSoundPlayer.play_sound(SND_CONFIRM)
	else:
		enemy_control.visible = false



# BattleData 为 Dialog 时把玩家藏到屏幕外；为 Button 时通过 text_type 显示当前战斗的 display_name（前缀 [can_end=0] 禁止确认结束）；其他状态清空并隐藏打字机。文本变化时会重新开始打字。
func display_dialog() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	var player : Array = get_tree().get_nodes_in_group("BattlePlayerSoul")
	if battle.is_empty() or !is_instance_valid(battle[0]) :
		return
	if BattleData.button_state == "Dialog" :
		_skip = false
		if !player.is_empty() and is_instance_valid(player[0]) :
			player[0].position = Vector2(-999, -999)
	if BattleData.button_state == "Button" :
		var target_text : String = "[can_end=0]" + battle[0].display_name
		if text_type.typer_text != target_text :
			text_type.visible = true
			text_type.restart(target_text)
			text_type._skip = _skip
	else:
		if text_type.typer_text != "" :
			text_type.restart("")
		text_type.visible = false


# DealingDamageTimer 超时：调用当前战斗的 damage_popup() 显示伤害弹窗。
func _on_dealing_damage_timer_timeout() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	if battle.is_empty() or !is_instance_valid(battle[0]) :
		return
	battle[0].damage_popup()


# AfterDealingDamageTimer 超时：把 _attack_state 置为 2，调用 battle.after_dealing_damage(1) 并清除 _skip 标志。
func _on_after_dealing_damage_timer_timeout() -> void:
	var battle : Array = get_tree().get_nodes_in_group("Battle")
	_attack_state = 2
	if battle.is_empty() or !is_instance_valid(battle[0]) :
		return
	battle[0].after_dealing_damage(1)
	_skip = false
