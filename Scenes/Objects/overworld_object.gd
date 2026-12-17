# ============================================================================
# 文件：Scenes/Objects/overworld_object.gd
# 作用：大地图可交互物体基类（class_name：OverworldObject）。
# 读码提示：继承 StaticBody2D；Frisk 用 RayCast2D 找到碰撞体后调用 _on_player_action()。
# ============================================================================
#
class_name OverworldObject extends StaticBody2D


# 交互钩子，默认什么也不做；告示牌、箱子、存档点等子类重写它。
func _on_player_action() -> void:
	pass
