# ============================================================================
# 文件：AutoLoad/OverworldUIManager/save_ui.gd
# 作用：探索场景存档点面板。
# 读码提示：打开面板时若原先不可见，会把玩家 HP 恢复到满值并播放治疗音效。
# 读码提示：面板内可选 SAVE / 返回；保存后切换为第二状态，显示保存完成提示。
# ============================================================================
#
extends OverworldUIPanel


# 打开面板的帧号：同步显示后忽略打开当帧的 confirm/cancel，避免打开操作被面板同帧再次消费。
var _opened_frame : int = -1

@export var name_label : Label
@export var lv_label : Label
@export var time_label : Label
@export var room_label : Label
@export var color_control : Control
@export var options_control : Control
@export var save_text_label : Label
@export var soul_cursor : Sprite2D
@export var option1_marker : Marker2D
@export var option2_marker : Marker2D


const HEAL : AudioStream = preload("uid://g10rx16fu885")
const SAVE : AudioStream = preload("uid://bw442kev2ihbx")
const SAVED_TEXT : String = "File saved."


# state=1 是 SAVE/返回 选择阶段，state=2 是保存完成提示阶段；select_index 是当前选项。
var state : int = 1
var select_index : int = 1


# 同步刷新菜单、重置状态并显示选项；如果面板原本不可见，会先治疗到满 HP 再显示。
func ui_show() -> void:
	update_menu()
	state = 1
	select_index = 1
	color_control.modulate = Color.WHITE
	options_control.visible = true
	save_text_label.text = SAVED_TEXT
	save_text_label.visible = false
	var was_visible : bool = visible
	visible = true
	_opened_frame = Engine.get_process_frames()
	if !was_visible :
		GameData.player_hp = GameData.player_maxhp
		GlobalSoundPlayer.play_sound(HEAL)


# 立即隐藏面板。
func ui_hide() -> void:
	visible = false


# 面板可见时处理输入：cancel 关闭；state=1 时左右切换 SAVE/返回、confirm 执行保存或关闭；state=2 时 confirm 关闭。同时把灵魂光标移到对应选项。
func _process(_delta: float) -> void:
	if !visible or Engine.get_process_frames() <= _opened_frame :
		return
	if visible :
		if Input.is_action_just_pressed("cancel") :
			OverworldUIManager.hide_save_ui()
			return

		if state == 1 :
			if Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right") :
				select_index = 2 if select_index == 1 else 1
			elif Input.is_action_just_pressed("confirm") :
				if select_index == 1 :
					if _save() :
						state = 2
						GlobalSoundPlayer.play_sound(SAVE)
						color_control.modulate = Color.YELLOW
						options_control.visible = false
						save_text_label.text = SAVED_TEXT
						save_text_label.visible = true
				else:
					OverworldUIManager.hide_save_ui()
					return

			if select_index == 1 :
				soul_cursor.global_position = option1_marker.global_position
			else:
				soul_cursor.global_position = option2_marker.global_position
		else:
			if Input.is_action_just_pressed("confirm") :
				OverworldUIManager.hide_save_ui()
				return


# 调用 GameData.save_file() 写入存档；失败时显示错误并返回 false，仅在成功后刷新上次存档信息。
func _save() -> bool:
	var save_error : Error = GameData.save_file()
	if save_error != OK :
		save_text_label.text = "保存失败：" + error_string(save_error)
		save_text_label.visible = true
		return false
	update_menu()
	return true


# 显示 previous_*（上次存档信息），把游玩秒数格式化为“分:秒”后写入时间标签。
func update_menu() -> void:
	name_label.text = GameData.player_previous_name
	lv_label.text = "LV " + str(int(GameData.player_previous_lv))
	var total_seconds : int = int(GameData.player_previous_time)
	var minute : int = floori(float(total_seconds) / 60.0)
	var second : int = total_seconds % 60
	time_label.text = "%d:%02d" % [minute, second]
	room_label.text = GameData.player_previous_room
