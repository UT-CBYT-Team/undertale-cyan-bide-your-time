# ============================================================================
# 文件：Scenes/TextTyper/text_typer.gd
# 作用：逐字显示文本的 RichTextLabel 扩展（class_name：TextTyper）。
# 读码提示：支持自定义方括号标签，由 print_char() 手动解析：wait、speed、*、align、@、can_skip、can_end、skip、font。
# 读码提示：遇到未知标签或未闭合的方括号时按普通文本原样显示；不是完整的 BBCode 解析器。
# ============================================================================
#
class_name TextTyper extends RichTextLabel


signal typer_finished()
signal typer_confirm()


# 原始文本（含自定义标签），由外部通过 restart() 设置。
@export_multiline() var typer_text : String = ""
# 常规字符的输出间隔（秒）；[speed=...] 标签会临时改变这个值，restart() 时恢复默认值。
@export var speed : float = 0.02
# 为 true 时，确认结束后 queue_free() 自己。
@export var auto_destory : bool = false
@export var sound : AudioStream = preload("uid://mpt2amqn0vjg")


# progress_index 指向下一个待处理字符；_timer 是角色间隔计时；_waiting_timer 来自 [wait=...]。
var progress_index : int = 0
var _timer : float = 0.0
var _waiting_timer : float = 0.0
var _is_typing : bool = true
# 流程开关：_can_skip 控制 cancel 跳过，_can_end 控制 confirm 触发 typer_confirm，_skip 由外部脚本强制快进。
var _can_skip : bool = true
var _can_end : bool = true
var _skip : bool = false
# 默认速度与初始字体覆盖：restart() 时恢复，避免 [speed]/[font] 标签跨文本残留。
var _defaults_captured : bool = false
var _default_speed : float = 0.02
var _default_font : Font = null
var _default_font_override : bool = false


# 启动时记录初始速度和字体覆盖状态。
func _ready() -> void:
	_capture_defaults()


# 记录初始导出速度与场景自带的字体覆盖。
func _capture_defaults() -> void:
	if _defaults_captured :
		return
	_defaults_captured = true
	_default_speed = speed
	_default_font_override = has_theme_font_override("normal_font")
	if _default_font_override :
		_default_font = get_theme_font("normal_font")


# 逐帧驱动打字：先处理 [wait] 计时；正在打字时，cancel 或 _skip 可（在 _can_skip 允许时）一次性输出剩余字符，否则按 speed 逐字输出并播放音效；打完后发 typer_finished；随后 confirm（且 _can_end）发出 typer_confirm，auto_destory 为 true 时释放自身。
func _process(delta: float) -> void:
	if _waiting_timer > 0.0 :
		_waiting_timer -= delta
	else:
		if _is_typing :
			if !is_typer_finished() :
				if Input.is_action_just_pressed("cancel") or _skip :
					if _can_skip :
						while progress_index < typer_text.length() :
							print_char()
				else:

					if _timer <= 0.0 :
						_timer = speed
						print_char()
						if sound :
							GlobalSoundPlayer.play_sound(sound)
					else:
						_timer -= delta
			else:
				_is_typing = false
				typer_finished.emit()
		else:
			if Input.is_action_just_pressed("confirm") and _can_end :
				typer_confirm.emit()
				if auto_destory :
					queue_free()


# 处理下一个字符：若为 "[" 就找最近的 "]" 并取出内部内容，按 "key=values" 解析后交给 encode_bbcode()；未知标签或不配对的 "[" 按普通文本原样显示。
func print_char() -> void:
	if progress_index < 0 or progress_index >= typer_text.length() :
		return
	var _char : String = typer_text[progress_index]

	if _char == "[" :
		var right : int = typer_text.findn("]", progress_index)
		if right == -1 :
			# 未闭合的方括号按字面量输出，保证进度一定会推进。
			add_text("[")
			progress_index += 1
			return
		var bbcode_content : String = typer_text.substr(progress_index+1, right-progress_index-1)
		var eq_index : int = bbcode_content.find("=")
		var key : String = bbcode_content if eq_index == -1 else bbcode_content.substr(0, eq_index)
		var values_string : String = "" if eq_index == -1 else bbcode_content.substr(eq_index + 1)

		if !encode_bbcode(key, values_string):
			add_text("[" + bbcode_content + "]")

		progress_index += bbcode_content.length() + 2
	else:
		add_text(_char)
		progress_index += 1


# 把布尔标签值解析成 bool：字符串 "false"/"0"/"no"/"off" 为 false，其余非空值按常见真值解析。
func _parse_bool(value : Variant) -> bool:
	if typeof(value) == TYPE_BOOL :
		return value
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT :
		return float(value) != 0.0
	var text : String = str(value).strip_edges().to_lower()
	return text in ["true", "1", "yes", "on"]


# 解析自定义标签：把逗号分隔的值转成 int/float/String，再按 key 分派：wait 设置等待秒数、speed 调整速度、* 输出 "* "、align 输出两个空格、@ 输出一个空格、can_skip/can_end/skip 设置布尔开关、font 加载字体覆盖；未知 key 或缺值返回 false。
func encode_bbcode(key : String, values_string : String) -> bool:
	var str_array : PackedStringArray = values_string.split(",", false)
	var variant_array : Array[Variant] = []
	for i : String in str_array :
		if i.is_valid_int() :
			variant_array.append(i.to_int())
		elif i.is_valid_float() :
			variant_array.append(i.to_float())
		else:
			variant_array.append(i)

	match key :
		"wait":
			if variant_array.is_empty() or typeof(variant_array[0]) not in [TYPE_INT, TYPE_FLOAT] :
				return false
			_waiting_timer = maxf(0.0, float(variant_array[0]))
		"speed":
			if variant_array.is_empty() or typeof(variant_array[0]) not in [TYPE_INT, TYPE_FLOAT] :
				return false
			speed = maxf(0.0001, float(variant_array[0]))
		"*":
			append_text("* ")
		"align":
			append_text("  ")
		"@":
			append_text(" ")
		"can_skip":
			_can_skip = true if variant_array.is_empty() else _parse_bool(variant_array[0])
		"can_end":
			_can_end = true if variant_array.is_empty() else _parse_bool(variant_array[0])
		"skip":
			_skip = true if variant_array.is_empty() else _parse_bool(variant_array[0])
		"font":
			if variant_array.is_empty() :
				return false
			var font_path : String = str(variant_array[0])
			if font_path.is_empty() or !ResourceLoader.exists(font_path) :
				return false
			var loaded : Resource = load(font_path)
			if !(loaded is Font) :
				return false
			add_theme_font_override("normal_font", loaded)
		_:
			return false

	return true


# 重置文本、进度和计时器，并恢复 _can_skip/_can_end/_is_typing 以及默认 speed 与字体覆盖。
func restart(txt : String):
	_capture_defaults()
	text = ""
	typer_text = txt
	progress_index = 0
	_timer = 0.0
	_waiting_timer = 0.0
	_can_skip = true
	_can_end = true
	_is_typing = true
	_skip = false
	speed = _default_speed
	if _default_font_override and _default_font != null :
		add_theme_font_override("normal_font", _default_font)
	else:
		remove_theme_font_override("normal_font")


# 进度索引达到文本长度时视为打字完成。
func is_typer_finished() -> bool:
	return progress_index >= typer_text.length()
