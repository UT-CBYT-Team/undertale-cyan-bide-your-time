# ============================================================================
# 文件：Scenes/Battle/PlayerSoul/battle_player_soul.gd
# 作用：战斗中玩家灵魂的移动、受击闪烁与伤害判定（class_name：BattlePlayerSoul）。
# 读码提示：角色为 CharacterBody2D，方向输入来自全局 input map（left/right/up/down）；按下 cancel 时速度减半。
# 读码提示：hit_judgment() 每帧扫描重叠的 Area，发现 hurtbox 区域就调用子类可重写的 on_hit(color)。
# ============================================================================
#
class_name BattlePlayerSoul extends CharacterBody2D


@export var can_move : bool = true
@export var soul_sprite : AnimatedSprite2D
@export var soul_collision_area : Area2D
@export var soul_collision_shape : CollisionShape2D


# 移动速度（像素/秒），在物理帧内按 delta 结算，不随渲染帧率变化。
const SPEED : float = 120.0
const SND_HIT = preload("uid://iunbbgmorqyi")
# 受击闪烁切换间隔（秒）。
const BLINK_INTERVAL : float = 0.13


# hit_timer 是受击无敌剩余时间（秒）；_blink_timer 控制闪烁相位。
var hit_timer : float = 0.0
var _blink_timer : float = 0.0


# 受击回调占位：基类什么也不做，子类可重写以处理不同颜色的弹幕。
func on_hit(color : int) -> void:
	pass


# 物理帧：执行伤害判定，并在 can_move 允许时按速度移动灵魂。
func _physics_process(delta: float) -> void:
	hit_judgment(delta)
	if can_move :
		moved()


# 读取左右和上下轴，重置旋转/上方向，按固定速度（cancel 时减半）设置 velocity 后调用 move_and_slide()。
func moved() -> void :
	rotation_degrees = 0
	up_direction = Vector2(0, -1)
	var direction : Vector2 = Input.get_vector("left", "right", "up", "down")
	var speed_scale : float = 0.5 if Input.is_action_pressed("cancel") else 1.0
	velocity = direction * SPEED * speed_scale
	move_and_slide()


# 按秒减少无敌时间并在无敌期间交替透明度；随后遍历重叠 Area，发现 hurtbox 时调用 on_hit(color) 并结束本次检测。
func hit_judgment(delta : float) -> void:
	if hit_timer > 0.0 :
		hit_timer = maxf(0.0, hit_timer - delta)
		_blink_timer += delta
		if _blink_timer >= BLINK_INTERVAL :
			_blink_timer = 0.0
			if soul_sprite.modulate.a >= 0.99 :
				soul_sprite.modulate.a = 0.5
			else:
				soul_sprite.modulate.a = 1.0
	else:
		_blink_timer = 0.0
		soul_sprite.modulate.a = 1.0

	for area in soul_collision_area.get_overlapping_areas() :
		if area is hurtbox :
			on_hit(area.color)
			break


# 造成一次伤害的辅助方法：仅在无敌时间为 0 时生效，扣 HP（下限 0）、闪白、按需播放受击音效并让战斗镜头震动。
func hurt(num = 3.0, invincibility : float = 0.0, sound = true, Shake = Vector2(3, 1)) -> void:
	if hit_timer <= 0.0 :
		hit_timer = maxf(0.0, float(invincibility))
		GameData.player_hp = maxf(0.0, GameData.player_hp - float(num))
		soul_sprite.modulate.a = 0.5
		if sound :
			GlobalSoundPlayer.play_sound(SND_HIT)
		var camera : Array = get_tree().get_nodes_in_group("BattleCamera")
		if camera.is_empty() :
			return
		camera[0].ShakeScreen(Shake.x, Shake.y)
