# ============================================================================
# 文件：Scenes/Battle/Bullets/battle_bullet.gd
# 作用：弹幕节点基类（class_name：BattleBullet）。
# 读码提示：只保存一个显示用的 Sprite2D 和一个 hurtbox 引用，具体的弹幕移动/碰撞逻辑留给继承脚本或场景。
# ============================================================================
#
class_name BattleBullet extends Node2D


# 弹幕显示精灵。
@export var sprite : Sprite2D
# 伤害判定区域（hurtbox 继承 Area2D，见 hurt_box.gd）。
@export var hb : hurtbox
