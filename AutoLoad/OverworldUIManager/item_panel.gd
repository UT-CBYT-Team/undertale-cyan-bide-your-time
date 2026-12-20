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


# 同步显示面板，重置两级选择状态，并用物品栏内容填充 Label。
func ui_show() -> void:
	visible = true
	_opened_frame = Engine.get_process_frames()
	item_select = 0
	item_action_select = 0
	selected = false

	var labels : Array[Node] = v_box_container.get_children()
	var index : int = 0
	for label : Node in labels:
		if label is Label :
			if index < GameData.player_inventory.size() :
				var item : BaseItem = GameData.player_inventory[index]
				if is_instance_valid(item) :
					label.text = item._get_display_name()
					label.visible = true
				else:
					label.visible = false
			else:
				label.visible = false
			index += 1
	item_player_ui_soul.position = Vector2(27.0, 46.0 + item_select * 32)


# 隐藏面板并发出 ui_hided 信号。
func ui_hide() -> void:
	visible = false
	ui_hided.emit()


# 处理两级输入：未进入动作选择时上下移动物品；确认后进入动作选择，用左右在 0..2 间切换动作并调用对应物品方法，最后把文本交给 OverworldDialogManager。
func _process(_delta: float) -> void:
	if !visible or Engine.get_process_frames() <= _opened_frame :
		return
	if !selected :
		var capacity : int = mini(GameData.player_inventory_capacity, GameData.player_inventory.size())
		if Input.is_action_just_pressed("up"):
			item_select -= 1
			if item_select <= -1 :
				item_select = 0
			else:
				GlobalSoundPlayer.play_sound(CHOOSE)
		elif Input.is_action_just_pressed("down"):
			item_select += 1
			if item_select > capacity - 1:
				item_select = maxi(capacity - 1, 0)
			else:
				GlobalSoundPlayer.play_sound(CHOOSE)

		item_player_ui_soul.position = Vector2(27.0, 46.0 + item_select * 32)

		if Input.is_action_just_pressed("confirm"):
			if capacity <= 0 or item_select < 0 or item_select >= GameData.player_inventory.size() \
				or !is_instance_valid(GameData.player_inventory[item_select]) :
				return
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
			if item_select < 0 or item_select >= GameData.player_inventory.size() :
				OverworldUIManager.hide_menu_ui()
				return
			var item : BaseItem = GameData.player_inventory[item_select]
			if !is_instance_valid(item) :
				OverworldUIManager.hide_menu_ui()
				return
			var text_list : Array[String] = []
			match item_action_select :
				0:
					item._used(item_select)
					text_list = item.used_text
					if !text_list.is_empty() :
						GameData.remove_inventory_item(item)
				1:
					item._info(item_select)
					text_list = item.info_text
				2:
					item._drop(item_select)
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
