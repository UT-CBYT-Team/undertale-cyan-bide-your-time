# ============================================================================
# 文件：Scenes/Menu/menu.gd
# 作用：标题/开始菜单脚本，继承 Control。
# 读码提示：保留原作者在文件顶部的两行说明：大地图代码来自烟汐忆梦的 godot-ut 教程，战斗部分为原作者编写。
# ============================================================================
#
extends Control 
#Overworld代码来自烟汐忆梦的godot-ut教程代码
#Battle则由我自己编写完成


@export var next_scene : PackedScene


@onready var sprite_2d: Sprite2D = $Sprite2D


# Timer 超时后显示标题精灵。
func _on_timer_timeout() -> void:
	sprite_2d.visible = true


# 按下 confirm 且 next_scene 有效时，通过 SceneManager 直接切换到下一场景（不带过渡动画）。
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") and next_scene != null :
		SceneManager.goto_scene_packed(next_scene)
