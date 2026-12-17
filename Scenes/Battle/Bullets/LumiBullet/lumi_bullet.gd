# ============================================================================
# 文件：Scenes/Battle/Bullets/LumiBullet/lumi_bullet.gd
# 作用：示例弹幕。继承 BattleBullet，带有速度、存活时间和旋转，
#       离开屏幕或被清理时自动销毁。
# ============================================================================
class_name LumiBullet
extends BattleBullet


# 直线速度（像素/秒）。
var velocity : Vector2 = Vector2.ZERO
var age : float = 0.0
var max_lifetime : float = 8.0
# 每帧旋转角度，仅用于视觉。
var spin_speed : float = 70.0


# 进入场景树时先给判定区一个默认伤害，防止忘记调用 setup() 时出现 0 伤害。
func _ready() -> void:
	if is_instance_valid(hb) :
		hb.color = 4


# 由回合脚本调用：设置速度、伤害（写入 hurtbox.color）、存活时间和颜色。
func setup(new_velocity : Vector2, damage : int = 4, lifetime : float = 8.0, \
		tint : Color = Color(1.0, 1.0, 0.85)) -> void:
	velocity = new_velocity
	max_lifetime = lifetime
	if is_instance_valid(hb) :
		hb.color = damage
	if is_instance_valid(sprite) :
		sprite.modulate = tint


# 直线移动；出界或超过寿命时销毁自己。
func _process(delta : float) -> void:
	global_position += velocity * delta
	rotation += deg_to_rad(spin_speed) * delta
	age += delta
	if age >= max_lifetime or global_position.x < -80.0 or global_position.x > 720.0 \
		or global_position.y < -80.0 or global_position.y > 560.0 :
		queue_free()
