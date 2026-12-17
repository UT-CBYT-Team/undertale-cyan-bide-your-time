# ============================================================================
# 文件：Scenes/TextTyper/text_typer.gd
# 作用：逐字显示文本的 RichTextLabel 扩展（class_name：TextTyper）。
# 读码提示：支持自定义方括号标签，由 print_char() 手动解析：wait、speed、*、align、@、can_skip、can_end、skip、font。
# 读码提示：遇到未知标签时会把原样文本（含方括号）追加进去；不是完整的 BBCode 解析器。
# ============================================================================
#
class_name TextTyper extends RichTextLabel


signal typer_finished()
signal typer_confirm()


# 原始文本（含自定义标签），由外部通过 restart() 设置。
@export_multiline() var typer_text : String = ""
# 常规字符的输出间隔（秒）；[speed=...] 标签会直接改这个值。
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


# 处理下一个字符：若为 "[" 就找最近的 "]" 并取出内部内容，按 "key=values" 解析后交给 encode_bbcode()；未知标签原样追加。普通字符直接 append_text。
func print_char() -> void:
	var _char : String = typer_text[progress_index]

	
	
	if _char == "[" :
		var right : int = typer_text.findn("]", progress_index)
		if right != -1 :
			
			var bbcode_content : String = typer_text.substr(progress_index+1, right-progress_index-1)
			var key : String = bbcode_content.get_slice("=", 0)
			var values_string : String = bbcode_content.get_slice("=", 1)
			
			if !encode_bbcode(key, values_string):
				append_text("[" + bbcode_content + "]")
				
			progress_index += bbcode_content.length() + 2
	else:
		append_text(_char)
		progress_index += 1
	


# 解析自定义标签：把逗号分隔的值转成 int/float/String，再按 key 分派：wait 设置等待秒数、speed 调整速度、* 输出 "* "、align 输出两个空格、@ 输出一个空格、can_skip/can_end/skip 设置布尔开关、font 加载字体覆盖；未知 key 返回 false。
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
			_waiting_timer = variant_array[0]
		"speed":
			speed = variant_array[0]
		"*":
			append_text("* ")
		"align":
			append_text("  ")
		"@":
			append_text(" ")
		"can_skip":
			_can_skip = bool(variant_array[0])
		"can_end":
			_can_end = bool(variant_array[0])
		"skip":
			_skip = bool(variant_array[0])
		"font":
			add_theme_font_override("normal_font", load(variant_array[0]))
		_:
			return false
			
			
	return true


# 重置文本、进度和计时器，并恢复 _can_skip/_can_end/_is_typing 等状态；speed 与字体覆盖不会在这里恢复为初始值。
func restart(txt : String):
	text = ""
	typer_text = txt
	progress_index = 0
	_timer = 0.0
	_waiting_timer = 0.0
	_can_skip = true
	_can_end = true
	_is_typing = true
	_skip = false


# 进度索引达到文本长度时视为打字完成。
func is_typer_finished() -> bool:
	return progress_index >= typer_text.length()
