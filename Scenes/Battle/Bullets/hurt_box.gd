# ============================================================================
# 文件：Scenes/Battle/Bullets/hurt_box.gd
# 作用：弹幕伤害判定区域（class_name：hurtbox）。
# 读码提示：BattlePlayerSoul.hit_judgment() 会在重叠 Area 中查找名字包含 hurtbox 的区域，并把 color 传给 on_hit()。
# ============================================================================
#
class_name hurtbox extends Area2D


# 伤害类型编号，默认 0；由具体弹幕在生成时设置。
var color : int = 0
