# ============================================================================
# 文件：AutoLoad/OverworldUIManager/box_ui.gd
# 作用：探索场景中的“箱子/储物箱”双栏物品转移面板。
# 读码提示：左列读取 GameData.player_inventory，右列读取 GameData.player_box_inventory；确认时调用 GameData 的移动方法。
# ============================================================================
#
extends OverworldUIPanel


# 打开面板的帧号：同步显示后忽略打开当帧的 confirm/cancel，避免打开操作被面板同帧再次消费。
var _opened_frame : int = -1

@export var inventory_item_container : VBoxContainer
@export var box_item_container : VBoxContainer
@export var soul_cursor : Sprite2D
@export var inventory_maker : Marker2D
@export var box_maker : Marker2D


# 当前列（1=物品栏，2=箱子）与当前行索引，上下移动的范围按容器大小限制。
var _select_inventory : int = 1
var _select_index : int = 0


# 面板可见时处理输入：左右切换物品栏/箱子列，上下移动槽位，confirm 执行移动，cancel 关闭箱子面板；同时把灵魂光标放到对应列当前位置。
func _process(_delta: float) -> void:
	if !visible or Engine.get_process_frames() <= _opened_frame :
		return
	if visible :
		if Input.is_action_just_pressed("cancel"):
			OverworldUIManager.hide_box_ui()
			return
		if _select_inventory == 1 :
			if Input.is_action_just_pressed("right"):
				_select_inventory = 2
				_select_index = 0
			if Input.is_action_just_pressed("up"):
				_select_index -= 1
			elif Input.is_action_just_pressed("down"):
				_select_index += 1
			elif Input.is_action_just_pressed("confirm"):
				GameData.move_item_form_inventory_to_box(_select_index)
				update_menu()
			_select_index = clampi(_select_index, 0, GameData.player_inventory.size() - 1)

			soul_cursor.global_position = inventory_maker.global_position
			soul_cursor.global_position.y += _select_index * 32
		else:
			if Input.is_action_just_pressed("left"):
				_select_inventory = 1
				_select_index = 0
			if Input.is_action_just_pressed("up"):
				_select_index -= 1
			elif Input.is_action_just_pressed("down"):
				_select_index += 1
			elif Input.is_action_just_pressed("confirm"):
				GameData.move_item_form_box_to_inventory(_select_index)
				update_menu()
			_select_index = clampi(_select_index, 0, GameData.player_box_inventory.size() - 1)

			soul_cursor.global_position = box_maker.global_position
			soul_cursor.global_position.y += _select_index * 32


# 重置选择状态、刷新列表并同步显示面板。
func ui_show():
	_select_inventory = 1
	_select_index = 0
	update_menu()
	visible = true
	_opened_frame = Engine.get_process_frames()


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
			if index < GameData.player_inventory.size() :
				var item : BaseItem = GameData.player_inventory[index]
				if is_instance_valid(item) :
					node.display_name = item._get_display_name()
				else:
					node.display_name = ""
			else:
				node.display_name = ""
			index += 1

	index = 0

	for node : Node in box_item_container.get_children() :
		if node is BoxMenuItem :
			if index < GameData.player_box_inventory.size() :
				var item : BaseItem = GameData.player_box_inventory[index]
				if is_instance_valid(item) :
					node.display_name = item._get_display_name()
				else:
					node.display_name = ""
			else:
				node.display_name = ""
			index += 1
