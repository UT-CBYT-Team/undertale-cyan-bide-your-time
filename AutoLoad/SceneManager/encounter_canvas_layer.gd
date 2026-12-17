# ============================================================================
# 文件：AutoLoad/SceneManager/encounter_canvas_layer.gd
# 作用：遭遇战切入演出的 CanvasLayer 脚本。
# 读码提示：SceneManager.encounter_animation_start() 会调用它；它把玩家当前位置同步到画布层、播放感叹号与闪魂动画，最后把灵魂收到下方后隐藏。
# ============================================================================
#
extends CanvasLayer


@export var background_rect : ColorRect
@export var player_position_marker2d : Marker2D
@export var player_sprite2d : AnimatedSprite2D
@export var soul_sprite2d : Sprite2D
@export var exclamation_sprite2d : Sprite2D

# 三个遭遇音效：进入提示、闪魂、下落收尾。
const SND_ENCOUNTER_1 = preload("uid://cygfes0ajw6ow")
const SND_ENCOUNTER_2 = preload("uid://cixn5vyllnsdn")
const SND_ENCOUNTER_3 = preload("uid://ksj8xjdwbu2o")



# 重置所有演出节点为不可见，并把玩家精灵与灵魂精灵的位置归零。
func reset_visibility() -> void:
	background_rect.visible = false
	player_sprite2d.visible = false
	soul_sprite2d.visible = false
	exclamation_sprite2d.visible = false
	player_sprite2d.position = Vector2.ZERO
	soul_sprite2d.position = Vector2.ZERO


# 从 Player 组取玩家，把玩家世界坐标经当前画布变换换算到该层的 PlayerPosition，并让玩家精灵播放当前朝向 dir。
func sync_player_position() -> void:
	var nodes : Array[Node] = get_tree().get_nodes_in_group("Player")
	if nodes.is_empty() :
		return
	var player : CharacterBody2D = nodes[0]
	var player_global_position : Vector2 = player.global_position
	player_position_marker2d.global_position = \
		get_viewport().canvas_transform * player_global_position
	player_sprite2d.play(player.dir)


# 完整遭遇演出：清场并同步位置、播放遭遇音效、可选感叹号停顿 0.5 秒、显示黑底和玩家精灵、循环闪三次灵魂、最后用 Tween 把灵魂移到 (48,454)。
func encounter_animation_start(excla : bool = true) -> void:
	reset_visibility()
	sync_player_position()
	GlobalSoundPlayer.play_sound(SND_ENCOUNTER_1)
	if excla :
		exclamation_sprite2d.visible = true
		await get_tree().create_timer(0.5).timeout
		exclamation_sprite2d.visible = false
	background_rect.visible = true
	player_sprite2d.visible = true
	for i : int in 3 :
		GlobalSoundPlayer.play_sound(SND_ENCOUNTER_2)
		soul_sprite2d.visible = true
		await get_tree().create_timer(0.05).timeout
		soul_sprite2d.visible = false
		await get_tree().create_timer(0.05).timeout
	player_sprite2d.visible = false
	soul_sprite2d.visible = true
	GlobalSoundPlayer.play_sound(SND_ENCOUNTER_3)
	var tween : Tween = get_tree().create_tween()
	tween.tween_property(soul_sprite2d, "global_position", Vector2(48, 454), 0.5)
	await tween.finished
	await get_tree().create_timer(0.2).timeout
	reset_visibility()
	return
