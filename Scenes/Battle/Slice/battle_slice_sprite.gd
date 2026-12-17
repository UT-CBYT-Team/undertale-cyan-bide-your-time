# ============================================================================
# 文件：Scenes/Battle/Slice/battle_slice_sprite.gd
# 作用：攻击斩击特效的 AnimatedSprite2D 脚本。
# 读码提示：由 battle_menu_info.new_slice_animation() 实例化并调用 play_animation()；播放完毕后自行释放。
# ============================================================================
#
extends AnimatedSprite2D


@onready var slice_sprite: AnimatedSprite2D = $"."


const SND_SLICE : AudioStream = preload("uid://6m2oj46wkruv")


# 播放斩击动画与斩击音效，等待 animation_finished 后 queue_free()。
func play_animation() -> void:
	slice_sprite.play()
	GlobalSoundPlayer.play_sound(SND_SLICE)
	await slice_sprite.animation_finished
	queue_free()
