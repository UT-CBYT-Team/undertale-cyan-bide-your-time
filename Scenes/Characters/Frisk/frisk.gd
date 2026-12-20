# ============================================================================
# 文件：Scenes/Characters/Frisk/frisk.gd
# 作用：大地图玩家角色 Frisk 的控制脚本（CharacterBody2D）。
# 读码提示：处理方向移动、四向动画、面向射线交互以及打开主菜单。
# 读码提示：全局对话、菜单、箱子、存档面板或场景切换动画进行中时，角色会停止移动并播放 idle 动画。
# ============================================================================
#
extends CharacterBody2D


@export var animated_sprite: AnimatedSprite2D
@export var ray_cast: RayCast2D


const CHOOSE : AudioStream = preload("uid://suyat3ua5s23")
const CONFIRM : AudioStream = preload("uid://bxw3hsmxibamf")
# 移动速度（像素/秒）：保持原 60 物理帧下约 83.3 像素/秒的手感，但不随物理帧率变化。
const SPEED : float = 5000.0 / 60.0
# state 为 idle/move，dir 为 down/up/left/right；两者拼接得到动画名。
var state : String = "idle"
var dir : String = "down"


# 若任意全局 UI/对话或场景切换动画处于活动状态，只播放 idle 动画并提前返回；否则依次处理移动、动画、交互输入和 move_and_slide()。
func _physics_process(delta: float) -> void:
	if OverworldDialogManager._started or \
		OverworldUIManager.menu_visible() or\
		OverworldUIManager.box_visible() or\
		OverworldUIManager.save_visible() or\
		SceneManager.animation_playing:
		animated_sprite.play("idle_" + dir)
		return
	move(delta)
	process_animation()
	process_action()
	move_and_slide()


# 读取四向输入并归一化；有输入时按 SPEED 设置 velocity、把 ray_cast 指向移动方向并置状态为 move，否则速度归零并回到 idle。
# move_and_slide() 内部会乘以物理帧 delta，所以 velocity 直接使用像素/秒。
func move(_delta : float) -> void:
	var move_dir : Vector2 = Input.get_vector("left", "right", "up", "down").normalized()
	if move_dir :
		velocity = move_dir * SPEED
		ray_cast.target_position = move_dir * 20
		state = "move"
	else :
		velocity = Vector2.ZERO
		state = "idle"
		

# 根据 velocity 的 x/y 更新四向 dir，然后用 state + "_" + dir 播放对应动画。
func process_animation() -> void:
	if velocity.x != 0 :
		if velocity.x > 0 : 
			dir = "right"
		elif velocity.x < 0 : 
			dir = "left"
	if velocity.y != 0 :
		if velocity.y > 0 : 
			dir = "down"
		elif velocity.y < 0 : 
			dir = "up"
	
	
	var anim : String = state + "_" + dir
	animated_sprite.play(anim)


# confirm 时用 ray_cast 检测碰撞体，若为 OverworldObject 就调用其 _on_player_action()；menu 时打开探索主菜单并播放选择音效。
func process_action() -> void:
	if Input.is_action_just_pressed("confirm") :
		ray_cast.force_raycast_update()
		if ray_cast.is_colliding() :
			var collider : Object = ray_cast.get_collider()
			if collider is OverworldObject :
				collider.call("_on_player_action")
	elif Input.is_action_just_pressed("menu"):
		OverworldUIManager.show_menu_ui()
		GlobalSoundPlayer.play_sound(CHOOSE)
