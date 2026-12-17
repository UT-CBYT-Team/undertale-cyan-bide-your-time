# ============================================================================
# 文件：AutoLoad/SceneManager/scene_manager.gd
# 作用：场景切换与遭遇演出入口（Autoload：SceneManager）。
# 读码提示：负责按路径或 PackedScene 切换场景、播放淡入淡出动画，以及记录下一个场景的出生点编号 spawn_id。
# 读码提示：animation_playing 为 true 时 Frisk 会冻结大地图输入。
# ============================================================================
#
extends CanvasLayer


@export var animation_player : AnimationPlayer
@export var fader : ColorRect
@export var encounter_canvas_layer : CanvasLayer


var current_scene : PackedScene
var animation_playing : bool = false
var spawn_id : int = -1


# 检查路径存在并加载为 PackedScene 后立即切换；不满足条件时返回 Error.FAILED。
func goto_scene_path(path : String) -> Error:
	if FileAccess.file_exists(path) :
		var packed_scene : Resource = load(path)
		if packed_scene is PackedScene :
			current_scene = packed_scene
			return get_tree().change_scene_to_packed(packed_scene)
	return Error.FAILED
	

# 记录当前场景并直接切换到传入的 PackedScene。
func goto_scene_packed(packed : PackedScene) -> Error:
	current_scene = packed
	return get_tree().change_scene_to_packed(packed)


# 带淡入淡出动画的切场景：animation_playing 置 true，按 in_anim 播放 change_scene_in，切换场景，按 out_anim 播放 change_scene_out，最后恢复标记。
func change_scene_animation(packed : PackedScene, in_anim : bool = true\
	,out_anim : bool = true) -> void:
	animation_playing = true
	if in_anim :
		animation_player.play("change_scene_in")
		await animation_player.animation_finished
	goto_scene_packed(packed)
	if out_anim :
		animation_player.play("change_scene_out")
		await animation_player.animation_finished
	animation_playing = false


# 从路径加载 PackedScene 后转调 change_scene_animation；路径不存在或不是 PackedScene 时什么也不做。
func change_scene_animation_to_path(path : String, in_anim : bool = true\
	,out_anim : bool = true) -> void:
	if FileAccess.file_exists(path) :
		var packed_scene : Resource = load(path)
		if packed_scene is PackedScene :
			change_scene_animation(packed_scene, in_anim, out_anim)


# 遭遇敌人时：先标记动画进行中，等待 encounter_canvas_layer 的遭遇演出，再按路径切换场景（不播 in 动画，只播 out 动画）。
func encounter_start(path : String, excla : bool = true) -> void:
	animation_playing = true
	await encounter_canvas_layer.encounter_animation_start(excla)
	change_scene_animation_to_path(path, false, true)
	animation_playing = false
