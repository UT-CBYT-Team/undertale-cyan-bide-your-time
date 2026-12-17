# ============================================================================
# 文件：Scenes/Battle/Arena/battle_arena.gd
# 作用：战斗竞技场（class_name：BattleArena），控制战斗框的形状、位置与四边碰撞墙。
# 读码提示：outer 与 inner 两个 Polygon2D 组成 5 像素宽的外框；up/down/left/right 表示竞技场中心到四边的距离。
# 读码提示：Player 状态时，每帧都会被 arena_update 拉回中心并恢复默认尺寸；Enemy 状态才启用静态碰撞墙。
# ============================================================================
#
class_name BattleArena extends Node2D




@export var outer : Polygon2D
@export var inner : Polygon2D
@export var mask_pointlight : PointLight2D
@export var static_body : StaticBody2D
@export_category("Size")
@export var up : float = 65.0
@export var down : float = 65.0
@export var left : float = 283.0
@export var right : float = 283.0


# 外框厚度。
const Thickness = 5.0


# moving / stretching 防止同一时间叠加多次移动或缩放 Tween。
var moving : bool = false
var stretching : bool = false


# 每帧调用 arena_update() 重建多边形并更新光照遮罩，再调用 init_shape() 更新四边墙。
func _process(delta: float) -> void:
	arena_update()
	init_shape()


# 根据四边距离重写 outer/inner 多边形的四个角，调整 mask_pointlight 缩放与位置；若当前是 Player 状态，把竞技场固定回 (320,320)、尺寸 65/65/283/283。
func arena_update() -> void:
	var op = outer.polygon
	var ip = inner.polygon
	op[0] = Vector2(-left - 5.0, -up - 5.0)
	ip[0] = Vector2(-left, -up)
	op[1] = Vector2(right + 5.0, -up - 5.0)
	ip[1] = Vector2(right, -up)
	op[2] = Vector2(right + 5.0, down + 5.0)
	ip[2] = Vector2(right, down)
	op[3] = Vector2(-left - 5.0, down + 5.0)
	ip[3] = Vector2(-left, down)
	outer.polygon = op
	inner.polygon = ip
	mask_pointlight.scale = Vector2((left + right) / 1000.0, (up + down) / 1000.0)
	mask_pointlight.position.x = (-left + right) / 2.0
	mask_pointlight.position.y = (-up + down) / 2.0
	if BattleData.get_state() == "Player" :
		arena_move_to(320.0, 320.0)
		arena_resize(65.0, 65.0, 283.0, 283.0)


# Enemy 状态下启用四个 StaticBody 子碰撞体，否则禁用；并按当前边界重新设置四面墙的位置和缩放。
func init_shape():
	if BattleData.get_state() == "Enemy" :
		for i in static_body.get_child_count() :
			static_body.get_child(i).disabled = false
	else:
		for i in static_body.get_child_count() :
			static_body.get_child(i).disabled = true
	var xscale = left + right
	var yscale = up + down
	var posx = -left + right
	var posy = -up + down
	static_body.get_child(0).position = Vector2(posx/2, -(up + Thickness * 0.5))
	static_body.get_child(1).position = Vector2(posx/2, (down + Thickness * 0.5))
	static_body.get_child(2).position = Vector2(-(left + Thickness * 0.5), posy/2)
	static_body.get_child(3).position = Vector2((right + Thickness * 0.5), posy/2)
	static_body.get_child(0).scale = Vector2(xscale + Thickness * 2.0, Thickness)
	static_body.get_child(1).scale = Vector2(xscale + Thickness * 2.0, Thickness)
	static_body.get_child(2).scale = Vector2(Thickness, yscale + Thickness * 2.0)
	static_body.get_child(3).scale = Vector2(Thickness, yscale + Thickness * 2.0)


# 用 Tween 把竞技场移动到 (x,y)。未指定 speed 时按位移最大值 ×0.008 估算时长；moving 标志避免重入。
func arena_move_to(x : float = position.x, y : float = position.y, speed : float = 0.5):
	if not moving :
		moving = true
		var new_speed = false
		if not speed :
			new_speed = true
		var tween = create_tween()
		var _max = max(x - position.x, y - position.y)
		if new_speed :
			tween.tween_property(self, "position", Vector2(x, y), abs(_max)*0.008).set_trans(Tween.TRANS_LINEAR)
		else:
			tween.tween_property(self, "position", Vector2(x, y), speed).set_trans(Tween.TRANS_LINEAR)
		await tween.finished
		moving = false


# 用四个 Tween 同时改变上/下/左/右边界。未指定 speed 时按变化量最小值 ×0.002 估算时长；stretching 标志避免重入，最后等待上边和右边 Tween 结束。
func arena_resize(_up : float, _down : float, _left : float, _right : float, speed = null) -> void:
	if not stretching:
		stretching = true
		var new_speed = false
		if not speed :
			new_speed = true
		var tween_up = create_tween()
		var tween_down = create_tween()
		var tween_left = create_tween()
		var tween_right = create_tween()
		var min_w = min(_left - left, _right - right)
		var min_h = min(_up - up, _down - down)
		if new_speed :
			tween_up.tween_property(self, "up", _up, abs(min_h)*0.002).set_trans(Tween.TRANS_LINEAR)
			tween_down.tween_property(self, "down", _down, abs(min_h)*0.002).set_trans(Tween.TRANS_LINEAR)
			tween_left.tween_property(self, "left", _left, abs(min_w)*0.002).set_trans(Tween.TRANS_LINEAR)
			tween_right.tween_property(self, "right", _right, abs(min_w)*0.002).set_trans(Tween.TRANS_LINEAR)
		else:
			tween_up.tween_property(self, "up", _up, speed).set_trans(Tween.TRANS_LINEAR)
			tween_down.tween_property(self, "down", _down, speed).set_trans(Tween.TRANS_LINEAR)
			tween_left.tween_property(self, "left", _left, speed).set_trans(Tween.TRANS_LINEAR)
			tween_right.tween_property(self, "right", _right, speed).set_trans(Tween.TRANS_LINEAR)
		await tween_up.finished
		await tween_right.finished
		stretching = false
