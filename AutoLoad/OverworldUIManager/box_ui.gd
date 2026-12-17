# ============================================================================
# 文件：AutoLoad/OverworldUIManager/box_ui.gd
# 作用：探索场景中的“箱子/储物箱”双栏物品转移面板。
# 读码提示：左列读取 GameData.player_inventory，右列读取 GameData.player_box_inventory；确认时调用 GameData 的移动方法。
# ============================================================================
#
extends OverworldUIPanel


@export var inventory_item_container : VBoxContainer
@export var box_item_container : VBoxContainer
@export var soul_cursor : Sprite2D
@export var inventory_maker : Marker2D
@export var box_maker : Marker2D


# 当前列（1=物品栏，2=箱子）与当前行索引，上下移动的范围分别在 _process 中 clamp 到 0..7 和 0..9。
var _select_inventory : int = 1
var _select_index : int = 0


# 面板可见时处理输入：左右切换物品栏/箱子列，上下移动槽位，confirm 执行移动，cancel 关闭箱子面板；同时把灵魂光标放到对应列当前位置。
func _process(delta: float) -> void:
	if visible :
		if Input.is_action_just_pressed("cancel"):
			OverworldUIManager.hide_box_ui()
		if _select_inventory == 1 :
			if Input.is_action_just_pressed("right"):
				_select_inventory = 2
			if Input.is_action_just_pressed("up"):
				_select_index -= 1
			elif Input.is_action_just_pressed("down"):
				_select_index += 1
			elif Input.is_action_just_pressed("confirm"):
				GameData.move_item_form_inventory_to_box(_select_index)
				update_menu()
			_select_index = clamp(_select_index, 0, 7)
			
			soul_cursor.global_position = inventory_maker.global_position
			soul_cursor.global_position.y += _select_index * 32
		else:
			if Input.is_action_just_pressed("left"):
				_select_inventory = 1
			if Input.is_action_just_pressed("up"):
				_select_index -= 1
			elif Input.is_action_just_pressed("down"):
				_select_index += 1
			elif Input.is_action_just_pressed("confirm"):
				GameData.move_item_form_box_to_inventory(_select_index)
				update_menu()
			_select_index = clamp(_select_index, 0, 9)
			
			soul_cursor.global_position = box_maker.global_position
			soul_cursor.global_position.y += _select_index * 32


# 重置选择状态、刷新列表，等待 0.025 秒后显示面板。
func ui_show():
	_select_inventory = 1
	_select_index = 0
	update_menu()
	await get_tree().create_timer(0.025).timeout
	visible = true


# 隐藏面板并重置选择状态。
func ui_hide():
	visible = false
	_select_inventory = 1
	_select_index = 0


# 遍历两个容器里的 BoxMenuItem，把当前物品显示名写入对应项；空槽写成空字符串。
func update_menu() -> void:
	var index : int = 0
	
	for node : Node in inventory_item_container.get_children() :
		if node is BoxMenuItem :
			var item : BaseItem = GameData.player_inventory[index]
			if is_instance_valid(item) :
				node.display_name = item._get_display_name()
			else:
				node.display_name = ""
			index += 1
	
	index = 0
	
	for node : Node in box_item_container.get_children() :
		if node is BoxMenuItem :
			var item : BaseItem = GameData.player_box_inventory[index]
			if is_instance_valid(item) :
				node.display_name = item._get_display_name()
			else:
				node.display_name = ""
			index += 1
