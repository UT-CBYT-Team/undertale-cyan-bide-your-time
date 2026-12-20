# ============================================================================
# 文件：Scenes/Objects/Trigger/EncounterTrigger/encounter_trigger.gd
# 作用：遭遇战触发器，继承 OverworldTrigger。
# ============================================================================
#
extends OverworldTrigger


# 遭遇战场景路径（导出为 .tscn 文件选择器）。
@export_file("*.tscn") var encounter_scene : String


# 玩家进入区域时调用 SceneManager.encounter_start(encounter_scene)，使用默认 excla=true 触发遭遇演出并切到战斗场景；切换进行中忽略重复触发。
func _on_trigger(_body : CharacterBody2D) -> void:
	if SceneManager.animation_playing :
		return
	SceneManager.encounter_start(encounter_scene)
