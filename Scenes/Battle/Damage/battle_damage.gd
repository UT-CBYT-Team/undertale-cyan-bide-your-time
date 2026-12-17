# ============================================================================
# 文件：Scenes/Battle/Damage/battle_damage.gd
# 作用：原版风格的战斗伤害显示（class_name：BattleDamage）。
# 读码提示：数字来自 damagetext.png 的像素字图集（Hachicro），按 0..9 的区域
#          拼成 NinePatchRect；MISS / BLOCKED 使用 miss.png / blocked.png。
# 读码提示：外部只需调用 show_number() / show_miss() / show_blocked()。
#          显示、放大回弹、保持、淡出和自动隐藏都由本组件负责。
# ============================================================================
class_name BattleDamage
extends Control


@export var damage_sprite : AnimatedSprite2D
@export var damage_number_control : Control

const DAMAGE_TEXTURE : Texture2D = preload("res://Assets/Sprites/Battle/UI/damagetext.png")
const DIGIT_HEIGHT : float = 30.0

# 伤害数字的停留节奏：0.07 秒回弹 + 0.48 秒保持 + 0.14 秒淡出 ≈ 0.69 秒。
# 这个时长特意略短于 Battle 的 AfterDealingDamageTimer（1.5 秒 - 0.8 秒），
# 避免数字一直挂到敌人的下一个对话/回合里。
const POP_TIME : float = 0.07
const HOLD_TIME : float = 0.48
const FADE_TIME : float = 0.14
const POP_SCALE : float = 1.12

# MISS / BLOCKED 在 SpriteFrames 的 default 动画中的帧号。
const SPRITE_FRAME_MISS : int = 0
const SPRITE_FRAME_BLOCKED : int = 1

# 数字字符到图集区域的映射：x/y/w/h 用于 region_rect，size_x 是横排占用宽度。
const damage_region_rect : Dictionary = {
	"1" = {x = 394.0, y = 122.0, w = 17.0, h = 28.0, size_x = 20.0, size_y = 30.0},
	"2" = {x = 436.0, y = 62.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"3" = {x = 64.0, y = 62.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"4" = {x = 281.0, y = 32.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"5" = {x = 219.0, y = 32.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"6" = {x = 95.0, y = 62.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"7" = {x = 312.0, y = 32.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"8" = {x = 126.0, y = 92.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"9" = {x = 343.0, y = 62.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
	"0" = {x = 157.0, y = 62.0, w = 29.0, h = 28.0, size_x = 30.0, size_y = 30.0},
}

var _tween : Tween = null


# 初始化时完全隐藏，并拦掉鼠标事件，避免覆盖战斗输入。
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(damage_number_control) :
		damage_number_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stop_popup()


# 在 center（屏幕/世界坐标，以数字整体中心为准）显示一个原版风格伤害数字。
func show_number(amount : int, center : Vector2) -> void:
	_stop_popup()
	var total_width : float = _build_digits(str(amount))
	if total_width <= 0.0 :
		return
	damage_number_control.position = center - Vector2(total_width * 0.5, DIGIT_HEIGHT * 0.5)
	damage_number_control.pivot_offset = Vector2(total_width * 0.5, DIGIT_HEIGHT * 0.5)
	damage_number_control.scale = Vector2(POP_SCALE, POP_SCALE)
	damage_number_control.modulate = Color.WHITE
	damage_number_control.visible = true
	visible = true
	_play_popup(damage_number_control)


# 显示原版的 MISS 图（miss.png，118×30）。
func show_miss(center : Vector2) -> void:
	_show_sprite(SPRITE_FRAME_MISS, center)


# 显示原版的 BLOCKED 图（blocked.png，222×30），留给以后需要“被防御”提示的战斗。
func show_blocked(center : Vector2) -> void:
	_show_sprite(SPRITE_FRAME_BLOCKED, center)


# 立即隐藏并停止当前 Tween（例如战斗直接结束、返回大地图时）。 
func hide_now() -> void:
	_stop_popup()


# 显示 MISS / BLOCKED 的图片帧；AnimatedSprite2D 默认以中心为原点，因此 position 直接给中心。
func _show_sprite(frame : int, center : Vector2) -> void:
	_stop_popup()
	damage_sprite.stop()
	damage_sprite.animation = &"default"
	damage_sprite.frame = frame
	damage_sprite.position = center
	damage_sprite.scale = Vector2(POP_SCALE, POP_SCALE)
	damage_sprite.modulate = Color.WHITE
	damage_sprite.visible = true
	visible = true
	_play_popup(damage_sprite)


# 通用的弹出动画：快速缩回原尺寸，保持一下，再淡出隐藏。
func _play_popup(node : CanvasItem) -> void:
	if _tween != null and _tween.is_valid() :
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(node, "scale", Vector2.ONE, POP_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(HOLD_TIME)
	_tween.tween_property(node, "modulate:a", 0.0, FADE_TIME)
	_tween.tween_callback(_hide_popup)


# 一次弹出结束后只隐藏根节点，下一次显示会重新设置所有状态。
func _hide_popup() -> void:
	visible = false


# 停止并隐藏当前显示，同时给下一次显示复位，避免上一个 Tween / 缩放残留。
func _stop_popup() -> void:
	if _tween != null and _tween.is_valid() :
		_tween.kill()
	_tween = null
	if is_instance_valid(damage_sprite) :
		damage_sprite.stop()
		damage_sprite.visible = false
		damage_sprite.scale = Vector2.ONE
		damage_sprite.modulate = Color.WHITE
	if is_instance_valid(damage_number_control) :
		damage_number_control.visible = false
		damage_number_control.scale = Vector2.ONE
		damage_number_control.modulate = Color.WHITE
		_clear_digits()
	visible = false


# 按字符拼接数字：每个数字一个 NinePatchRect，横排放进 damage_number_control。
# 返回整串数字的总宽度，调用方据此把整体居中到目标点。
func _build_digits(text : String) -> float:
	var cursor_x : float = 0.0
	for character in text :
		if !damage_region_rect.has(character) :
			continue
		var region : Dictionary = damage_region_rect[character]
		var digit : NinePatchRect = NinePatchRect.new()
		digit.texture = DAMAGE_TEXTURE
		digit.region_rect = Rect2(region.x, region.y, region.w, region.h)
		digit.size = Vector2(region.size_x, region.size_y)
		digit.position = Vector2(cursor_x, 0.0)
		digit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		damage_number_control.add_child(digit)
		cursor_x += float(region.size_x)
	return cursor_x


# 清空上一次生成的数字节点。
func _clear_digits() -> void:
	if !is_instance_valid(damage_number_control) :
		return
	for child in damage_number_control.get_children() :
		damage_number_control.remove_child(child)
		child.queue_free()
