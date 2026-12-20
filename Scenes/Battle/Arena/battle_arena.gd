# ============================================================================
# 文件：Scenes/Battle/Arena/battle_arena.gd
# 作用：战斗竞技场（class_name：BattleArena），控制战斗框的形状、位置与四边碰撞墙。
# 读码提示：outer 与 inner 两个 Polygon2D 组成 5 像素宽的外框；up/down/left/right 表示竞技场中心到四边的距离。
# 读码提示：Player 状态时会回到中心并恢复默认尺寸；Enemy 状态才启用静态碰撞墙。几何形状只在边界/状态变化时重建。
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
const DEFAULT_POSITION : Vector2 = Vector2(320.0, 320.0)
const DEFAULT_UP : float = 65.0
const DEFAULT_DOWN : float = 65.0
const DEFAULT_LEFT : float = 283.0
const DEFAULT_RIGHT : float = 283.0


# moving / stretching 表示是否有动画中的移动/缩放 Tween；新的目标会安全终止旧 Tween 并重新定向。
var moving : bool = false
var stretching : bool = false
var _move_tween : Tween = null
var _resize_tween : Tween = null
var _move_seq : int = 0
var _resize_seq : int = 0
var _move_target : Vector2 = Vector2.ZERO
var _resize_target : Vector4 = Vector4.ZERO
# 缓存上一次应用几何后的边界与敌我状态，避免每帧重复重建多边形和碰撞墙。
var _geometry_initialized : bool = false
var _last_bounds : Vector4 = Vector4.ZERO
var _last_enemy_state : bool = false


# 每帧：Player 状态且未达默认布局时发起一次恢复 Tween；几何只在边界或状态变化时重建。
func _process(_delta: float) -> void:
	if BattleData.get_state() == "Player" :
		if not position.is_equal_approx(DEFAULT_POSITION) :
			arena_move_to(DEFAULT_POSITION.x, DEFAULT_POSITION.y)
		if not (is_equal_approx(up, DEFAULT_UP) and is_equal_approx(down, DEFAULT_DOWN) \
			and is_equal_approx(left, DEFAULT_LEFT) and is_equal_approx(right, DEFAULT_RIGHT)) :
			arena_resize(DEFAULT_UP, DEFAULT_DOWN, DEFAULT_LEFT, DEFAULT_RIGHT)
	_sync_geometry()


# 强制立即按当前边界重建多边形与碰撞墙（忽略缓存）。
func arena_update() -> void:
	_geometry_initialized = false
	_sync_geometry()


# 仅在边界或敌我状态变化时更新多边形、光照遮罩和四边碰撞墙。
func _sync_geometry() -> void:
	var bounds : Vector4 = Vector4(up, down, left, right)
	var is_enemy : bool = BattleData.get_state() == "Enemy"
	if _geometry_initialized and bounds == _last_bounds and is_enemy == _last_enemy_state :
		return
	_geometry_initialized = true
	_last_bounds = bounds
	_last_enemy_state = is_enemy

	var op : PackedVector2Array = outer.polygon
	var ip : PackedVector2Array = inner.polygon
	if op.size() < 4 :
		op.resize(4)
	if ip.size() < 4 :
		ip.resize(4)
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

	if static_body.get_child_count() < 4 :
		return
	for i : int in static_body.get_child_count() :
		static_body.get_child(i).disabled = not is_enemy
	var xscale : float = left + right
	var yscale : float = up + down
	var posx : float = -left + right
	var posy : float = -up + down
	static_body.get_child(0).position = Vector2(posx / 2.0, -(up + Thickness * 0.5))
	static_body.get_child(1).position = Vector2(posx / 2.0, (down + Thickness * 0.5))
	static_body.get_child(2).position = Vector2(-(left + Thickness * 0.5), posy / 2.0)
	static_body.get_child(3).position = Vector2((right + Thickness * 0.5), posy / 2.0)
	static_body.get_child(0).scale = Vector2(xscale + Thickness * 2.0, Thickness)
	static_body.get_child(1).scale = Vector2(xscale + Thickness * 2.0, Thickness)
	static_body.get_child(2).scale = Vector2(Thickness, yscale + Thickness * 2.0)
	static_body.get_child(3).scale = Vector2(Thickness, yscale + Thickness * 2.0)


# 保留旧入口：根据当前边界重新初始化碰撞墙（几何已缓存，必要时重建）。
func init_shape():
	var bounds : Vector4 = Vector4(up, down, left, right)
	if _geometry_initialized and bounds == _last_bounds and (BattleData.get_state() == "Enemy") == _last_enemy_state :
		return
	_sync_geometry()


# 用 Tween 把竞技场移动到 (x,y)。未指定 speed 时按位移最大值 ×0.008 估算时长；把新目标安全重定向到正在运行的移动 Tween。
func arena_move_to(x : float = position.x, y : float = position.y, speed = 0.5) -> void:
	var target : Vector2 = Vector2(x, y)
	if moving and _move_target.is_equal_approx(target) :
		return
	if is_equal_approx(position.x, x) and is_equal_approx(position.y, y) :
		if _move_tween != null and _move_tween.is_valid() :
			_move_seq += 1
			_move_tween.kill()
		moving = false
		return
	var duration : float = 0.0
	if speed == null or typeof(speed) not in [TYPE_INT, TYPE_FLOAT] or float(speed) <= 0.0 :
		duration = maxf(absf(x - position.x), absf(y - position.y)) * 0.008
	else:
		duration = float(speed)
	if duration <= 0.0 :
		return
	if _move_tween != null and _move_tween.is_valid() :
		_move_seq += 1
		_move_tween.kill()
	_move_seq += 1
	var seq : int = _move_seq
	moving = true
	_move_target = target
	var tween : Tween = create_tween()
	_move_tween = tween
	tween.tween_property(self, "position", target, duration).set_trans(Tween.TRANS_LINEAR)
	tween.finished.connect(func() -> void:
		if seq == _move_seq :
			moving = false
	)


# 用单个并行 Tween 同时改变上/下/左/右边界；新目标会终止旧 Tween 并重新定向，同一目标不会重复重启。
func arena_resize(_up : float, _down : float, _left : float, _right : float, speed = null) -> void:
	var target : Vector4 = Vector4(_up, _down, _left, _right)
	if stretching and _resize_target == target :
		return
	if is_equal_approx(up, _up) and is_equal_approx(down, _down) \
		and is_equal_approx(left, _left) and is_equal_approx(right, _right) :
		if _resize_tween != null and _resize_tween.is_valid() :
			_resize_seq += 1
			_resize_tween.kill()
		stretching = false
		return
	var duration : float = 0.0
	if speed == null or typeof(speed) not in [TYPE_INT, TYPE_FLOAT] or float(speed) <= 0.0 :
		var max_delta : float = maxf(
			maxf(absf(_up - up), absf(_down - down)),
			maxf(absf(_left - left), absf(_right - right))
		)
		duration = max_delta * 0.002
	else:
		duration = float(speed)
	if duration <= 0.0 :
		return
	if _resize_tween != null and _resize_tween.is_valid() :
		_resize_seq += 1
		_resize_tween.kill()
	_resize_seq += 1
	var seq : int = _resize_seq
	stretching = true
	_resize_target = target
	var tween : Tween = create_tween().set_parallel(true)
	_resize_tween = tween
	tween.tween_property(self, "up", _up, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_property(self, "down", _down, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_property(self, "left", _left, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_property(self, "right", _right, duration).set_trans(Tween.TRANS_LINEAR)
	tween.finished.connect(func() -> void:
		if seq == _resize_seq :
			stretching = false
	)
