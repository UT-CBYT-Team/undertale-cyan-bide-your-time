# ============================================================================
# 文件：AutoLoad/OverworldUIManager/call_panel.gd
# 作用：探索菜单中的“电话”面板。
# 读码提示：列出 GameData.player_telephone 中的电话；确认后调用电话对象的 _used()，把 used_text 交给全局对话框播放。
# 读码提示：选择范围使用电话已用容量 player_telephone_capacity，而不是物品栏容量。
# ============================================================================
#
extends OverworldUIPanel


# 打开面板的帧号：同步显示后忽略打开当帧的 confirm/cancel，避免打开操作被面板同帧再次消费。
var _opened_frame : int = -1

@export var call_player_ui_soul : Sprite2D
@onready var v_box_container: VBoxContainer = $VBoxContainer


const SND_CHOOSE : AudioStream = preload("uid://suyat3ua5s23")
const SND_CONFIRM : AudioStream = preload("uid://bxw3hsmxibamf")
const SND_CALL : AudioStream = preload("uid://c0unuc27lc02u")


# selected 表示是否已经确认使用电话；call_select 是当前有效电话列表的选中索引。
var selected : bool = false
var call_select : int = -1
# 当前面板中有效电话所在的真实槽位（允许电话列表存在空洞）。
var _valid_slots : Array[int] = []


# 同步显示面板，重置选择状态，并用电话列表填充 VBoxContainer 中的 Label。
func ui_show() -> void:
	visible = true
	_opened_frame = Engine.get_process_frames()
	call_select = 0
	selected = false

	var labels : Array[Label] = []
	for child : Node in v_box_container.get_children() :
		if child is Label :
			labels.append(child as Label)
	_valid_slots.clear()
	# 把有效电话的标签从前到后紧凑排列，隐藏剩余标签；_valid_slots 与可见行一一对应。
	var row : int = 0
	for slot : int in GameData.player_telephone.size() :
		if row >= labels.size() :
			break
		var telephone : BaseTelephone = GameData.player_telephone[slot]
		if !is_instance_valid(telephone) :
			continue
		var label : Label = labels[row]
		label.text = telephone._get_display_name()
		label.visible = true
		_valid_slots.append(slot)
		row += 1
	for hidden_row : int in range(row, labels.size()) :
		labels[hidden_row].visible = false
	call_select = 0 if !_valid_slots.is_empty() else -1
	# 光标按紧凑排列后的可见行索引（call_select）定位，与标签行保持一致。
	var selected_row : int = call_select if call_select >= 0 else 0
	call_player_ui_soul.position = Vector2(27.0, 46.0 + selected_row * 32)


# 隐藏面板并发出 ui_hided 信号。
func ui_hide() -> void:
	visible = false
	ui_hided.emit()


# 面板可见且未确认时处理上下选择、confirm 使用电话、cancel 关闭；选择后打开对话并在对话结束时经一次性连接隐藏整个菜单。
func _process(_delta: float) -> void:
	if !visible or Engine.get_process_frames() <= _opened_frame :
		return
	if !selected :
		var count : int = _valid_slots.size()
		if count <= 0 :
			if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm") :
				ui_hide()
			return
		call_select = clampi(call_select, 0, count - 1)
		if Input.is_action_just_pressed("up"):
			if call_select > 0 :
				call_select -= 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		elif Input.is_action_just_pressed("down"):
			if call_select < count - 1 :
				call_select += 1
				GlobalSoundPlayer.play_sound(SND_CHOOSE)
		if Input.is_action_just_pressed("confirm"):
			var slot : int = _valid_slots[call_select]
			if slot < 0 or slot >= GameData.player_telephone.size() :
				ui_hide()
				return
			var telephone : BaseTelephone = GameData.player_telephone[slot]
			if !is_instance_valid(telephone) :
				ui_hide()
				return
			selected = true
			var text_list : Array[String] = []
			telephone._used(slot)
			text_list = telephone.used_text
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
			GlobalSoundPlayer.play_sound(SND_CALL)
		elif Input.is_action_just_pressed("cancel"):
			ui_hide()
		var active_row : int = call_select if call_select >= 0 and call_select < _valid_slots.size() else 0
		call_player_ui_soul.position = Vector2(27.0, 46.0 + active_row * 32)
