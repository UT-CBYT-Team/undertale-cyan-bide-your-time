# ============================================================================
# 文件：Scenes/Objects/Trigger/NextRoomTrigger/next_room_trigger.gd
# 作用：切房间触发器，继承 OverworldTrigger。
# ============================================================================
#
extends OverworldTrigger


# 目标场景路径（导出为 .tscn 文件选择器）。
@export_file("*.tscn") var target_scene_filepath : String
# 目标场景中出生点的编号，会先写入 SceneManager.spawn_id。
@export var spawn_id : int = -1


# 带淡入淡出切到目标场景，并只在切换被接受时把出生点编号交给 SceneManager；切换进行中忽略重复触发，失败时向玩家反馈。
func _on_trigger(_body : CharacterBody2D) -> void:
	if SceneManager.animation_playing :
		return
	var result : Error = await SceneManager.change_scene_animation_to_path(target_scene_filepath, true, true, spawn_id)
	if result != OK :
		_report_transition_failure("场景切换失败，无法进入目标房间。", result)
