# ============================================================================
# 文件：AutoLoad/SceneManager/scene_manager.gd
# 作用：场景切换与遭遇演出入口（Autoload：SceneManager）。
# 读码提示：负责按路径或 PackedScene 切换场景、播放淡入淡出动画，以及记录下一个场景的出生点编号 spawn_id。
# 读码提示：animation_playing 为 true 时 Frisk 会冻结大地图输入，并阻止新的场景切换/遭遇重入。
# ============================================================================
#
extends CanvasLayer


@export var animation_player : AnimationPlayer
@export var fader : ColorRect
@export var encounter_canvas_layer : CanvasLayer


var current_scene : PackedScene
var animation_playing : bool = false
var spawn_id : int = -1
# 场景切换后保留 spawn_id 的帧数；到期仍未匹配出生点时自动清理，避免残留到后续场景。
var _spawn_reset_frames : int = 0


# 倒计时清理未被出生点消费的 spawn_id。
func _process(_delta : float) -> void:
	if _spawn_reset_frames > 0 :
		_spawn_reset_frames -= 1
		if _spawn_reset_frames == 0 :
			spawn_id = -1


# 通过 ResourceLoader 加载场景，支持 res:// 与 uid:// 路径；路径无效或不是 PackedScene 时返回 null。
func _load_scene(path : String) -> PackedScene:
	if path.is_empty() :
		return null
	if !ResourceLoader.exists(path) :
		return null
	var resource : Resource = load(path)
	if resource is PackedScene :
		return resource as PackedScene
	return null


# 场景切换前复位探索 UI 与全局对话框，避免旧场景的菜单/对话状态残留到新场景。
func _reset_overlays() -> void:
	if is_instance_valid(OverworldDialogManager) and OverworldDialogManager.has_method("reset_for_scene_change") :
		OverworldDialogManager.reset_for_scene_change()
	if is_instance_valid(OverworldUIManager) and OverworldUIManager.has_method("reset_for_scene_change") :
		OverworldUIManager.reset_for_scene_change()


# 检查路径存在并加载为 PackedScene 后立即切换；不满足条件时返回 Error.FAILED。
func goto_scene_path(path : String) -> Error:
	var packed_scene : PackedScene = _load_scene(path)
	if packed_scene != null :
		current_scene = packed_scene
		_reset_overlays()
		return get_tree().change_scene_to_packed(packed_scene)
	return Error.FAILED


# 记录当前场景并直接切换到传入的 PackedScene。
func goto_scene_packed(packed : PackedScene) -> Error:
	if packed == null :
		return Error.FAILED
	current_scene = packed
	_reset_overlays()
	var result : Error = get_tree().change_scene_to_packed(packed)
	if result == OK :
		_spawn_reset_frames = 2
	return result


# 实际播放切场景动画：可选淡入，切场景，再可选淡出。调用方负责维护 animation_playing 锁。
func _play_scene_change(packed : PackedScene, in_anim : bool, out_anim : bool) -> void:
	if in_anim :
		animation_player.play("change_scene_in")
		await animation_player.animation_finished
	goto_scene_packed(packed)
	if out_anim :
		animation_player.play("change_scene_out")
		await animation_player.animation_finished


# 带淡入淡出动画的切场景：animation_playing 置 true，按 in_anim 播放 change_scene_in，切换场景，按 out_anim 播放 change_scene_out，最后恢复标记。
func change_scene_animation(packed : PackedScene, in_anim : bool = true\
	,out_anim : bool = true) -> void:
	if animation_playing or packed == null :
		return
	animation_playing = true
	await _play_scene_change(packed, in_anim, out_anim)
	animation_playing = false


# 从路径加载 PackedScene 后播放切场景动画；只有场景有效且未在切换时才接受 next_spawn_id。
func change_scene_animation_to_path(path : String, in_anim : bool = true\
	,out_anim : bool = true, next_spawn_id : int = -1) -> void:
	if animation_playing :
		return
	var packed_scene : PackedScene = _load_scene(path)
	if packed_scene == null :
		return
	spawn_id = next_spawn_id
	animation_playing = true
	await _play_scene_change(packed_scene, in_anim, out_anim)
	animation_playing = false


# 遭遇敌人时：先标记动画进行中，等待 encounter_canvas_layer 的遭遇演出，再按路径切换场景（不播 in 动画，只播 out 动画），整个淡出结束后才解除标记。
func encounter_start(path : String, excla : bool = true) -> void:
	if animation_playing :
		return
	var packed_scene : PackedScene = _load_scene(path)
	if packed_scene == null :
		return
	animation_playing = true
	await encounter_canvas_layer.encounter_animation_start(excla)
	await _play_scene_change(packed_scene, false, true)
	animation_playing = false
