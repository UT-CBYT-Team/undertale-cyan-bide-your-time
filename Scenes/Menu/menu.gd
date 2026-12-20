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
var _save_error_label : Label = null


# 启动时若检测到存档读取失败，在标题画面提示玩家按确认备份损坏存档并开始新游戏。
func _ready() -> void:
	if GameData.is_save_write_blocked() :
		_save_error_label = Label.new()
		_save_error_label.text = "存档读取失败：按确认键将备份损坏存档并开始新游戏"
		_save_error_label.position = Vector2(120.0, 430.0)
		_save_error_label.add_theme_font_size_override("font_size", 18)
		add_child(_save_error_label)


# Timer 超时后显示标题精灵。
func _on_timer_timeout() -> void:
	sprite_2d.visible = true


# 按下 confirm 且 next_scene 有效时，先处理损坏存档恢复，再通过 SceneManager 切换到下一场景（不带过渡动画）。
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") and next_scene != null :
		if GameData.is_save_write_blocked() :
			var recover_error : Error = GameData.start_new_game(true)
			if recover_error != OK :
				if is_instance_valid(_save_error_label) :
					_save_error_label.text = "备份损坏存档失败：" + error_string(recover_error)
				return
		SceneManager.goto_scene_packed(next_scene)
