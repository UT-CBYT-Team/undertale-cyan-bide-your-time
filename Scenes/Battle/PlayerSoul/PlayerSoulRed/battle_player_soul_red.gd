# ============================================================================
# 文件：Scenes/Battle/PlayerSoul/PlayerSoulRed/battle_player_soul_red.gd
# 作用：红色灵魂。重写 on_hit(color) 真正处理弹幕伤害。
# 读码提示：BattlePlayerSoul.hit_judgment() 每帧扫描与灵魂重叠的 hurtbox，
#          并把 hurtbox.color 传给这里。示例约定：
#            color == 0 -> 使用默认伤害 3；
#            color > 0  -> 直接当作该弹幕的伤害数值。
#          你可以按自己的游戏规则改成“颜色类型 -> 伤害”的查表。
# ============================================================================
extends BattlePlayerSoul


# 默认伤害（hurtbox.color 为 0 时使用）。
@export var default_damage : float = 3.0
# 受击后的无敌帧数（按 _process 调用次数计，60 FPS 下 36 帧约 0.6 秒）。
@export var hit_invincibility_frames : int = 36


# 被弹幕命中：按 color 计算伤害并调用基类的 hurt()。
# hurt() 自带无敌帧，所以同一帧内多个 hurtbox 重叠也只会扣一次血。
func on_hit(color : int) -> void:
	var damage : float = default_damage if color == 0 else float(color)
	hurt(damage, hit_invincibility_frames)
