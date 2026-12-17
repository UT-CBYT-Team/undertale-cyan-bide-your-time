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


# 设置 SceneManager.spawn_id 为出生点编号，再调用 change_scene_animation_to_path() 带淡入淡出切到目标场景。
func _on_trigger(body : CharacterBody2D) -> void:
	SceneManager.spawn_id = spawn_id
	SceneManager.change_scene_animation_to_path(target_scene_filepath)
