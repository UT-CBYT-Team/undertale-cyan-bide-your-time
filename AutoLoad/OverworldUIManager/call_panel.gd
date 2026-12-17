# ============================================================================
# 文件：AutoLoad/OverworldUIManager/call_panel.gd
# 作用：探索菜单中的“电话”面板。
# 读码提示：列出 GameData.player_telephone 中的电话；确认后调用电话对象的 _used()，把 used_text 交给全局对话框播放。
# 读码提示：原代码在向下移动电话选择时用 GameData.player_inventory_capacity 作为上界，而不是电话容量；本次未改动。
# ============================================================================
#
extends OverworldUIPanel


@export var call_player_ui_soul : Sprite2D
@onready var v_box_container: VBoxContainer = $VBoxContainer


const SND_CHOOSE : AudioStream = preload("uid://suyat3ua5s23")
const SND_CONFIRM : AudioStream = preload("uid://bxw3hsmxibamf")
const SND_CALL : AudioStream = preload("uid://c0unuc27lc02u")


# selected 表示是否已经确认使用电话；call_select 是当前电话索引。
var selected : bool = false
var call_select : int = -1


# 等待 0.025 秒后显示面板，重置选择状态，并用电话列表填充 VBoxContainer 中的 Label。
func ui_show() -> void:
	await get_tree().create_timer(0.025).timeout
	visible = true
	call_select = 0
	selected = false
	
	var labels : Array[Node] = v_box_container.get_children()
	var index : int = 0
	for label : Node in labels:
		if label is Label :
			var telephone : BaseTelephone = GameData.player_telephone[index]
			if is_instance_valid(telephone) :
				label.text = telephone._get_display_name()
				label.visible = true
			else:
				label.visible = false
			index += 1
	

# 隐藏面板并发出 ui_hided 信号。
func ui_hide() -> void:
	visible = false
	ui_hided.emit()


# 面板可见且未确认时处理上下选择、confirm 使用电话、cancel 关闭；选择后打开对话并在对话结束时经一次性连接隐藏整个菜单。
func _process(delta: float) -> void:
	if visible :
		if !selected :
			if Input.is_action_just_pressed("up"):
				call_select -= 1
				if call_select <= -1 :
					call_select = 0
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
			elif Input.is_action_just_pressed("down"):
				call_select += 1
				if call_select > GameData.player_inventory_capacity - 1:
					call_select = GameData.player_inventory_capacity - 1
				else:
					GlobalSoundPlayer.play_sound(SND_CHOOSE)
			if Input.is_action_just_pressed("confirm"):
				selected = true
				var telephone : BaseTelephone = GameData.player_telephone[call_select]
				var text_list : Array[String] = []
				telephone._used(call_select)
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
			call_player_ui_soul.position = Vector2(27.0, 46.0 + call_select * 32)
