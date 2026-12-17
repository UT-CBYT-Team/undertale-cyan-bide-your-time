# ============================================================================
# 文件：Scenes/Objects/Trigger/trigger.gd
# 作用：大地图触发器基类（class_name：OverworldTrigger，继承 Area2D）。
# 读码提示：body_entered 时只对 Player 组中的角色调用 _on_trigger()；子类重写 _on_trigger 实现遭遇或切场景。
# ============================================================================
#
class_name OverworldTrigger extends Area2D


# Area2D 的 body_entered 信号回调：仅当 body 在 Player 组内时调用 _on_trigger()。
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") :
		_on_trigger(body as CharacterBody2D)
	
	
# 触发器钩子，默认空实现；EncounterTrigger 和 NextRoomTrigger 继承并重写它。
func _on_trigger(body : CharacterBody2D) -> void:
	pass
