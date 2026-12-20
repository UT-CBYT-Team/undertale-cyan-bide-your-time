# ============================================================================
# 文件：AutoLoad/SceneManager/scene_manager.gd
# 作用：场景切换与遭遇演出入口（Autoload：SceneManager）。
# 读码提示：负责按路径或 PackedScene 切换场景、播放淡入淡出动画，以及记录下一个场景的出生点编号 spawn_id。
# 读码提示：animation_playing 为 true 时 Frisk 会冻结大地图输入，并阻止新的场景切换/遭遇重入。
# ============================================================================
#
extends CanvasLayer


# 场景切换被场景树拒绝时发出；调用方既可 await 公开接口获取 Error，也可监听此信号统一处理失败。
signal scene_change_failed(error: Error)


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


# 通过 ResourceLoader 加载场景，支持 res:// 与 uid:// 路径；路径无效或不是 PackedScene 时返回 null，并发出 scene_change_failed 供调用方或触发器感知。
func _load_scene(path : String) -> PackedScene:
	if path.is_empty() :
		scene_change_failed.emit(Error.FAILED)
		return null
	if !ResourceLoader.exists(path) :
		scene_change_failed.emit(Error.FAILED)
		return null
	var resource : Resource = load(path)
	if resource is PackedScene :
		return resource as PackedScene
	scene_change_failed.emit(Error.FAILED)
	return null


# 场景切换前复位探索 UI 与全局对话框，避免旧场景的菜单/对话状态残留到新场景。
func _reset_overlays() -> void:
	if is_instance_valid(OverworldDialogManager) and OverworldDialogManager.has_method("reset_for_scene_change") :
		OverworldDialogManager.reset_for_scene_change()
	if is_instance_valid(OverworldUIManager) and OverworldUIManager.has_method("reset_for_scene_change") :
		OverworldUIManager.reset_for_scene_change()


# 内部切场景：仅在切换成功后提交 current_scene 并安排 spawn_id 清理；调用方负责持有 animation_playing 锁。
func _switch_to_packed(packed : PackedScene) -> Error:
	if packed == null :
		return Error.FAILED
	var result : Error = get_tree().change_scene_to_packed(packed)
	if result == OK :
		_reset_overlays()
		current_scene = packed
		_spawn_reset_frames = 2
	return result


# 检查路径存在并加载为 PackedScene 后立即切换；动画/其他切换进行中返回 ERR_BUSY，路径无效返回 FAILED。
func goto_scene_path(path : String) -> Error:
	if animation_playing :
		return ERR_BUSY
	var packed_scene : PackedScene = _load_scene(path)
	if packed_scene == null :
		return Error.FAILED
	return _switch_to_packed(packed_scene)


# 记录当前场景并直接切换到传入的 PackedScene；动画/其他切换进行中返回 ERR_BUSY，失败时不提交 current_scene。
func goto_scene_packed(packed : PackedScene) -> Error:
	if animation_playing :
		return ERR_BUSY
	return _switch_to_packed(packed)


# 播放一段过渡动画并等待结束；动画缺失时立即返回，循环/异常动画按长度 + 0.5 秒超时停止，避免永久锁死切场景。
func _play_animation_and_wait(anim_name : String) -> void:
	if !is_instance_valid(animation_player) or !animation_player.has_animation(anim_name) :
		push_warning("切场景动画缺失：" + anim_name)
		return
	var animation : Animation = animation_player.get_animation(anim_name)
	var max_duration_ms : int = int(maxf(0.1, (animation.length if animation != null else 0.0) + 0.5) * 1000.0)
	var start_ms : int = Time.get_ticks_msec()
	animation_player.play(anim_name)
	while animation_player.is_playing() and Time.get_ticks_msec() - start_ms < max_duration_ms :
		await get_tree().process_frame
	if animation_player.is_playing() :
		push_warning("切场景动画超时（可能为循环动画）：" + anim_name)
		animation_player.stop()


# 实际播放切场景动画：可选淡入，切场景，再可选淡出。调用方负责维护 animation_playing 锁；返回切场景结果，失败时淡出恢复画面。
func _play_scene_change(packed : PackedScene, in_anim : bool, out_anim : bool) -> Error:
	if in_anim :
		await _play_animation_and_wait("change_scene_in")
	var result : Error = _switch_to_packed(packed)
	if result != OK :
		# 切场景失败时旧场景仍在，需要淡出遮罩恢复可见；叠加层未被重置，保持原样。
		if in_anim :
			await _play_animation_and_wait("change_scene_out")
		return result
	if out_anim :
		await _play_animation_and_wait("change_scene_out")
	return OK


# 带淡入淡出动画的切场景：animation_playing 置 true，按 in_anim 播放 change_scene_in，切换场景，按 out_anim 播放 change_scene_out，最后恢复标记；返回切换结果并在失败时发出 scene_change_failed。
func change_scene_animation(packed : PackedScene, in_anim : bool = true\
	,out_anim : bool = true) -> Error:
	if animation_playing :
		return ERR_BUSY
	if packed == null :
		return Error.FAILED
	animation_playing = true
	var result : Error = await _play_scene_change(packed, in_anim, out_anim)
	animation_playing = false
	if result != OK :
		scene_change_failed.emit(result)
		return result
	return OK


# 从路径加载 PackedScene 后播放切场景动画；只有场景有效且未在切换时才接受 next_spawn_id；返回切换结果并在失败时恢复 spawn_id 与发出 scene_change_failed。
func change_scene_animation_to_path(path : String, in_anim : bool = true\
	,out_anim : bool = true, next_spawn_id : int = -1) -> Error:
	if animation_playing :
		return ERR_BUSY
	var packed_scene : PackedScene = _load_scene(path)
	if packed_scene == null :
		return Error.FAILED
	animation_playing = true
	var previous_spawn_id : int = spawn_id
	spawn_id = next_spawn_id
	var result : Error = await _play_scene_change(packed_scene, in_anim, out_anim)
	if result != OK :
		spawn_id = previous_spawn_id
	animation_playing = false
	if result != OK :
		scene_change_failed.emit(result)
		return result
	return OK


# 遭遇敌人时：先标记动画进行中，等待 encounter_canvas_layer 的遭遇演出，再按路径切换场景（不播 in 动画，只播 out 动画），整个淡出结束后才解除标记；返回切换结果并在失败时发出 scene_change_failed。
func encounter_start(path : String, excla : bool = true) -> Error:
	if animation_playing :
		return ERR_BUSY
	var packed_scene : PackedScene = _load_scene(path)
	if packed_scene == null :
		return Error.FAILED
	animation_playing = true
	await encounter_canvas_layer.encounter_animation_start(excla)
	var result : Error = await _play_scene_change(packed_scene, false, true)
	animation_playing = false
	if result != OK :
		scene_change_failed.emit(result)
		return result
	return OK
