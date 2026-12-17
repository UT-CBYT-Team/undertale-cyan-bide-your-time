# ============================================================================
# 文件：Scenes/Battle/PlayerSoul/battle_player_soul.gd
# 作用：战斗中玩家灵魂的移动、受击闪烁与伤害判定（class_name：BattlePlayerSoul）。
# 读码提示：角色为 CharacterBody2D，方向输入来自全局 input map（left/right/up/down）；按下 cancel 时速度减半。
# 读码提示：hit_judgment() 每个 _process 扫描重叠的 Area，发现 str(area) 文本中包含 hurtbox 的区域就调用子类可重写的 on_hit(color)。
# ============================================================================
#
class_name BattlePlayerSoul extends CharacterBody2D


@export var can_move : bool = true
@export var soul_sprite : AnimatedSprite2D
@export var soul_collision_area : Area2D
@export var soul_collision_shape : CollisionShape2D


const SPEED : float = 120.0
const SND_HIT = preload("uid://iunbbgmorqyi")


# timer 是 _process 帧计数器，用于控制闪烁频率；hit_timer 是受击无敌/闪烁的剩余帧数。
var timer : int = 0
var hit_timer : int = 0



# 受击回调占位：基类什么也不做，子类可重写以处理不同颜色的弹幕。
func on_hit(color : int) -> void:
	pass


# 每帧累加帧计数器、执行 hit_judgment()，并在 can_move 允许时更新移动。
func _process(delta: float) -> void:
	timer += 1
	hit_judgment()
	if can_move :
		moved()


# 读取左右和上下轴，重置旋转/上方向，按当前 FPS 换算速度（cancel 时为一半）后调用 move_and_slide()。
func moved() -> void :
	rotation_degrees = 0
	up_direction = Vector2(0, -1)
	var direction = [
		Input.get_axis("left", "right"),
		Input.get_axis("up", "down")
	]
	if Input.is_action_pressed("cancel"):
		velocity.x = direction[0] * Engine.get_frames_per_second() * SPEED / 2.0 / 60.0
		velocity.y = direction[1] * Engine.get_frames_per_second() * SPEED / 2.0 / 60.0
	else:
		velocity.x = direction[0] * Engine.get_frames_per_second() * SPEED / 60.0
		velocity.y = direction[1] * Engine.get_frames_per_second() * SPEED / 60.0
	
	move_and_slide()


# 若处于受击无敌计时，则每 8 帧在 alpha 1 和 0.5 间闪烁；否则保持不透明。接着遍历重叠 Area，str(area) 含 hurtbox 时调用 on_hit(color) 并计数。
func hit_judgment() -> void:
	if hit_timer > 0 :
		hit_timer -= 1
		if timer % 8 == 0 :
			if soul_sprite.modulate.a == 1 :
				soul_sprite.modulate.a = 0.5
			elif soul_sprite.modulate.a == 0.5 :
				soul_sprite.modulate.a = 1
	else:
		soul_sprite.modulate.a = 1

	
	var hurt_number : int = 0
	for i in soul_collision_area.get_overlapping_areas().size() :
		# 节点默认名是 "HurtBox"（大写），所以必须先转小写再判断，否则永远匹配不到。
		if str(soul_collision_area.get_overlapping_areas()[i]).to_lower().find("hurtbox") != -1 :
			on_hit(soul_collision_area.get_overlapping_areas()[i].color)
			hurt_number += 1


# 造成一次伤害的辅助方法：仅在 hit_timer 为 0 时生效，扣 HP（下限 0）、闪白、按需播放受击音效并让战斗镜头震动。注意参数 timer 与成员变量 timer 同名，函数内部使用的是局部参数。
func hurt(num = 3.0, timer = 0, sound = true, Shake = Vector2(3, 1)) -> void:
	if hit_timer == 0 :
		hit_timer = timer
		GameData.player_hp = max(0, GameData.player_hp - num)
		soul_sprite.modulate.a = 0.5
		if sound :
			GlobalSoundPlayer.play_sound(SND_HIT)
		var camera : Array = get_tree().get_nodes_in_group("BattleCamera")
		if camera.is_empty() :
			return
		camera[0].ShakeScreen(Shake.x, Shake.y)
