# ============================================================================
# 文件：Scenes/Battle/Bullets/BambooBullet/bamboo_bullet.gd
# 作用：Bamboo 的竹叶弹幕。继承 BattleBullet，直线下落、旋转、过期自毁。
# 伤害通过父类 BattleBullet 的 hb.color 传给玩家灵魂的 on_hit。
# ============================================================================
class_name BambooBullet
extends BattleBullet

var velocity : Vector2 = Vector2.ZERO
var age : float = 0.0
var max_lifetime : float = 8.0
var spin_speed : float = 70.0

func _ready() -> void:
	# 防止忘记调用 setup() 时出现 0 伤害（0 会被红魂当作默认伤害 3）。
	if is_instance_valid(hb):
		hb.color = 4
	if is_instance_valid(sprite) and sprite is AnimatedSprite2D:
		(sprite as AnimatedSprite2D).play(&"attack")


# 回合脚本调用：设置速度、伤害、寿命、颜色。
func setup(new_velocity : Vector2, damage : int = 4, lifetime : float = 8.0, \
		tint : Color = Color(0.72, 1.0, 0.62)) -> void:
	velocity = new_velocity
	max_lifetime = lifetime
	if is_instance_valid(hb):
		hb.color = damage
	if is_instance_valid(sprite):
		sprite.modulate = tint


# 直线移动；旋转、累计存活时间，出界或超过寿命时销毁自己。
func _process(delta : float) -> void:
	global_position += velocity * delta
	rotation += deg_to_rad(spin_speed) * delta
	age += delta
	if age >= max_lifetime or global_position.x < -80.0 or global_position.x > 720.0 \
		or global_position.y < -80.0 or global_position.y > 560.0 :
		queue_free()
