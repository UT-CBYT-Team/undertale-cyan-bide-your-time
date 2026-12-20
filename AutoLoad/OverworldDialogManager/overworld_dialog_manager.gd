# ============================================================================
# 文件：AutoLoad/OverworldDialogManager/overworld_dialog_manager.gd
# 作用：大地图/探索场景的全局对话框（Autoload：OverworldDialogManager）。
# 读码提示：对话框支持队列式普通文本和带两个选项的询问；选项完成后可调用传入的 Callable。
# 读码提示：打字机本体由 TextTyper 负责，本脚本只管理对话队列、选项和灵魂光标。
# ============================================================================
#
extends CanvasLayer


signal dialog_finished


@export var panel : Panel
@export var typer : TextTyper
@export var option_typer_1 : TextTyper
@export var option_typer_2 : TextTyper
@export var option_typer_marker_1 : Marker2D
@export var option_typer_marker_2 : Marker2D
@export var soul_cursor : Sprite2D
@export var select_ui_node : Control


# 对话队列：每个元素是一个 Dictionary，包含 text / is_option / option_text_1 / option_text_2 / callback；_goto_next 从队首 pop_front，所以按加入顺序播放。
var dialog_list : Array[Dictionary] = []
var _started : bool = false
# 状态标志：_started 控制是否处理输入；_can_select 要等两个选项都显示完才置 true。
var is_option : bool = false
var option_text_1 : String = ""
var option_text_2 : String = ""
# 选项回调：收到的参数是 1 或 2（1 对应选项一），由 dialog_select_add 传入。
var option_callback : Callable = Callable()


var _select_index : int = 1
var _can_select : bool = false
# 对话代次：每次开始/结束/切场景递增，用来丢弃延迟回调（选项打字等待）的过期结果。
var _dialog_token : int = 0
# 选项阶段：0 空闲/非选项，1 等主文本结束后的延迟，2 等选项一打字，3 等选项一后的延迟，4 等选项二打字，5 可确认选择。
var _option_stage : int = 0


# 初始化时调用 dialog_end() 隐藏面板。
func _ready() -> void:
	dialog_end()


# 每帧处理输入：选项模式下用左右切换 1/2，confirm 时调用回调；普通对话在打字完成后按 confirm 进入下一条或结束。
func _process(_delta: float) -> void:
	if _started :
		if is_option :
			if _can_select :
				if Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right") :
					_select_index = 2 if _select_index == 1 else 1
				match _select_index :
					1:
						soul_cursor.global_position = option_typer_marker_1.global_position
					2:
						soul_cursor.global_position = option_typer_marker_2.global_position
				if Input.is_action_just_pressed("confirm"):
					_can_select = false
					_option_stage = 0
					var callback : Callable = option_callback
					option_callback = Callable()
					if callback.is_valid():
						callback.callv([_select_index])
					if !_started :
						return
					if dialog_list.is_empty() :
						dialog_end()
					else:
						_goto_next()
		elif typer.is_typer_finished() :
			if Input.is_action_just_pressed("confirm"):
				if dialog_list.is_empty() :
					dialog_end()
				else:
					_goto_next()


# 向队尾追加一条普通对话，默认选项文本为 Yes / No、回调为空。
func dialog_add(msg : String) -> void:
	var dialog_dict : Dictionary = {
		"text" : msg,
		"is_option" : false,
		"option_text_1" : "Yes",
		"option_text_2" : "No",
		"callback" : Callable(),
	}
	dialog_list.append(dialog_dict)


# 向队尾追加一条带两个选项的对话，并记录选项文字和回调 Callable。
func dialog_select_add(msg : String, callback : Callable = Callable(), option_text_1 : String = "Yes", option_text_2 : String = "No") -> void:
	var dialog_dict : Dictionary = {
		"text" : msg,
		"is_option" : true,
		"option_text_1" : option_text_1,
		"option_text_2" : option_text_2,
		"callback" : callback,
	}
	dialog_list.append(dialog_dict)


# 显示面板、标记已启动，并立即取队首条目开始打字；队列为空时直接结束。
func dialog_start() -> void:
	if dialog_list.is_empty() :
		dialog_end()
		return
	_dialog_token += 1
	visible = true
	_started = true
	_can_select = false
	_goto_next()


# 立即隐藏面板、清除启动标记并发出 dialog_finished（幂等，可防止等待期间的重复结束与过期回调）。
func dialog_end() -> void:
	var was_active : bool = _started or visible
	_dialog_token += 1
	visible = false
	_started = false
	is_option = false
	_can_select = false
	_option_stage = 0
	option_callback = Callable()
	dialog_list.clear()
	if is_instance_valid(option_typer_1) :
		option_typer_1.restart("")
	if is_instance_valid(option_typer_2) :
		option_typer_2.restart("")
	if is_instance_valid(select_ui_node) :
		select_ui_node.visible = false
	if is_instance_valid(soul_cursor) :
		soul_cursor.visible = false
	if was_active :
		dialog_finished.emit()


# 断开所有一次性 dialog_finished 监听，避免切场景复位后旧面板回调在新场景误关刚打开的菜单。
func _disconnect_one_shot_listeners() -> void:
	var connections : Array = dialog_finished.get_connections()
	for connection : Dictionary in connections :
		var flags : int = int(connection.get("flags", 0))
		if (flags & CONNECT_ONE_SHOT) == 0 :
			continue
		var callback : Callable = connection.get("callable", Callable())
		if callback.is_valid() and dialog_finished.is_connected(callback) :
			dialog_finished.disconnect(callback)


# 切场景前复位对话状态：取消挂起的延迟回调与一次性监听并隐藏面板，不触发 dialog_finished。
func reset_for_scene_change() -> void:
	_dialog_token += 1
	_disconnect_one_shot_listeners()
	dialog_list.clear()
	visible = false
	_started = false
	is_option = false
	_can_select = false
	_option_stage = 0
	option_callback = Callable()
	if is_instance_valid(select_ui_node) :
		select_ui_node.visible = false
	if is_instance_valid(soul_cursor) :
		soul_cursor.visible = false


# 从队首 pop_front 取出下一条对话，装载选项文本和回调，调用 TextTyper.restart() 重显文本，并隐藏选项 UI 与灵魂光标。
func _goto_next() -> void:
	if dialog_list.is_empty() :
		dialog_end()
		return
	var dict : Dictionary = dialog_list.pop_front()
	is_option = dict["is_option"]
	option_text_1 = dict["option_text_1"]
	option_text_2 = dict["option_text_2"]
	option_callback = dict["callback"]
	_can_select = false
	_option_stage = 0
	if is_instance_valid(option_typer_1) :
		option_typer_1.restart("")
	if is_instance_valid(option_typer_2) :
		option_typer_2.restart("")
	select_ui_node.visible = false
	soul_cursor.visible = false
	typer.restart(dict["text"])


# 主文本打完：若是选项对话，就显示选项 UI，等待 0.5 秒后开始打选项一。
func _on_text_typer_typer_finished() -> void:
	if !_started or !is_option or _option_stage != 0 :
		return
	var token : int = _dialog_token
	_option_stage = 1
	select_ui_node.visible = true
	option_typer_1.text = ""
	option_typer_2.text = ""
	await get_tree().create_timer(0.5).timeout
	if token != _dialog_token or !_started or !is_option or _option_stage != 1 :
		return
	_option_stage = 2
	option_typer_1.restart(option_text_1)


# 选项一打完后等待 0.5 秒，再开始打选项二。
func _on_text_typer_option_1_typer_finished() -> void:
	if !_started or !is_option or _option_stage != 2 :
		return
	var token : int = _dialog_token
	_option_stage = 3
	await get_tree().create_timer(0.5).timeout
	if token != _dialog_token or !_started or !is_option or _option_stage != 3 :
		return
	_option_stage = 4
	option_typer_2.restart(option_text_2)


# 选项二打完后允许选择：默认选中第 1 项并显示灵魂光标。
func _on_text_typer_option_2_typer_finished() -> void:
	if !_started or !is_option or _option_stage != 4 :
		return
	_option_stage = 5
	_can_select = true
	_select_index = 1
	soul_cursor.visible = true
	soul_cursor.global_position = option_typer_marker_1.global_position
