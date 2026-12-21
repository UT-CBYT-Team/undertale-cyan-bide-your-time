# ============================================================================
# 文件：AutoLoad/OverworldUIManager/item_panel.gd
# 作用：探索菜单中的“物品”面板。
# 读码提示：流程分为两步：先上下选择物品，再左右选择 USE / INFO / DROP 三个动作；确认后调用物品的 _used / _info / _drop 并把对应文本送入全局对话框。
# 读码提示：USE/DROP 是否消耗物品由入口统一处理：只有产生对应文本时才按对象引用从背包移除。
# ============================================================================
#
extends OverworldUIPanel


# 打开面板的帧号：同步显示后忽略打开当帧的 confirm/cancel，避免打开操作被面板同帧再次消费。
var _opened_frame : int = -1

@export var item_player_ui_soul : Sprite2D
@export var use_action_marker : Marker2D
@export var info_action_marker : Marker2D
@export var drop_action_marker : Marker2D
@onready var v_box_container: VBoxContainer = $VBoxContainer


const CHOOSE : AudioStream = preload("uid://suyat3ua5s23")
const CONFIRM : AudioStream = preload("uid://bxw3hsmxibamf")


# selected=false 时正在选物品，true 时正在选动作；item_select / item_action_select 分别是两级索引。
var selected : bool = false
var item_select : int = -1
var item_action_select : int = -1
# 当前面板中有效物品所在的真实槽位（允许物品栏存在空洞）。
var _valid_slots : Array[int] = []


# 同步显示面板，重置两级选择状态，并用物品栏内容填充 Label。
func ui_show() -> void:
	visible = true
	_opened_frame = Engine.get_process_frames()
	item_select = 0
	item_action_select = 0
	selected = false

	var labels : Array[Label] = []
	for child : Node in v_box_container.get_children() :
		if child is Label :
			labels.append(child as Label)
	_valid_slots.clear()
	# 把有效物品的标签从前到后紧凑排列，隐藏剩余标签；_valid_slots 与可见行一一对应。
	var row : int = 0
	for slot : int in GameData.player_inventory.size() :
		if row >= labels.size() :
			break
		var item : BaseItem = GameData.player_inventory[slot]
		if !is_instance_valid(item) :
			continue
		var label : Label = labels[row]
		label.text = item._get_display_name()
		label.visible = true
		_valid_slots.append(slot)
		row += 1
	for hidden_row : int in range(row, labels.size()) :
		labels[hidden_row].visible = false
	item_select = 0 if !_valid_slots.is_empty() else -1
	# 光标按紧凑排列后的可见行索引（item_select）定位，与标签行保持一致。
	var selected_row : int = item_select if item_select >= 0 else 0
	item_player_ui_soul.position = Vector2(27.0, 46.0 + selected_row * 32)


# 隐藏面板并发出 ui_hided 信号。
func ui_hide() -> void:
	visible = false
	ui_hided.emit()


# 处理两级输入：未进入动作选择时上下移动物品；确认后进入动作选择，用左右在 0..2 间切换动作并调用对应物品方法，最后把文本交给 OverworldDialogManager。
func _process(_delta: float) -> void:
	if !visible or Engine.get_process_frames() <= _opened_frame :
		return
	if !selected :
		var count : int = _valid_slots.size()
		if count <= 0 :
			if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm") :
				ui_hide()
			return
		item_select = clampi(item_select, 0, count - 1)
		if Input.is_action_just_pressed("up"):
			if item_select > 0 :
				item_select -= 1
				GlobalSoundPlayer.play_sound(CHOOSE)
		elif Input.is_action_just_pressed("down"):
			if item_select < count - 1 :
				item_select += 1
				GlobalSoundPlayer.play_sound(CHOOSE)

		item_player_ui_soul.position = Vector2(27.0, 46.0 + item_select * 32)

		if Input.is_action_just_pressed("confirm"):
			selected = true
			GlobalSoundPlayer.play_sound(CONFIRM)
		elif Input.is_action_just_pressed("cancel"):
			ui_hide()
	else:
		if Input.is_action_just_pressed("left"):
			item_action_select -= 1
			if item_action_select <= -1 :
				item_action_select = 0
			else:
				GlobalSoundPlayer.play_sound(CHOOSE)
		if Input.is_action_just_pressed("right"):
			item_action_select += 1
			if item_action_select >= 3 :
				item_action_select = 2
			else:
				GlobalSoundPlayer.play_sound(CHOOSE)

		match item_action_select :
			0:
				item_player_ui_soul.global_position = use_action_marker.global_position
			1:
				item_player_ui_soul.global_position = info_action_marker.global_position
			2:
				item_player_ui_soul.global_position = drop_action_marker.global_position

		if Input.is_action_just_pressed("cancel"):
			selected = false
		elif Input.is_action_just_pressed("confirm"):
			if item_select < 0 or item_select >= _valid_slots.size() :
				OverworldUIManager.hide_menu_ui()
				return
			var slot : int = _valid_slots[item_select]
			if slot < 0 or slot >= GameData.player_inventory.size() :
				OverworldUIManager.hide_menu_ui()
				return
			var item : BaseItem = GameData.player_inventory[slot]
			if !is_instance_valid(item) :
				OverworldUIManager.hide_menu_ui()
				return
			var text_list : Array[String] = []
			match item_action_select :
				0:
					item._used(slot)
					text_list = item.used_text
					if !text_list.is_empty() :
						GameData.remove_inventory_item(item)
				1:
					item._info(slot)
					text_list = item.info_text
				2:
					item._drop(slot)
					text_list = item.drop_text
					if !text_list.is_empty() :
						GameData.remove_inventory_item(item)
			if !text_list.is_empty():
				for i : String in text_list :
					OverworldDialogManager.dialog_add(i)
				OverworldDialogManager.dialog_start()
				visible = false
				OverworldDialogManager.dialog_finished.connect(\
					OverworldUIManager.hide_menu_ui,\
					Object.CONNECT_ONE_SHOT
				)
			else:
				OverworldUIManager.hide_menu_ui()
