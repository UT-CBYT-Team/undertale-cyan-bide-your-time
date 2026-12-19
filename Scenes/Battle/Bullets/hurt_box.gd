# ============================================================================
# 文件：Scenes/Battle/Bullets/hurt_box.gd
# 作用：弹幕伤害判定区域（class_name：hurtbox）。
# 读码提示：BattlePlayerSoul.hit_judgment() 会在重叠 Area 中查找名字包含 hurtbox 的区域，并把 color 传给 on_hit()。
# ============================================================================
#
class_name hurtbox extends Area2D

@onready var judge: CollisionShape2D = $CollisionShape2D
@onready var sprite: AnimatedSprite2D = $"../AnimatedSprite2D"


# 伤害类型编号，默认 0；由具体弹幕在生成时设置。
var color : int = 0
var size := [3.0, 15.0, 16.0, 20.0, 18.0, 19.0, 17.0, 20.0, 21.0, 22.0, 21.0, 22.0, 23.0, 44.0, 103.0, 110.0, 136.0, 174.0]

func _ready() -> void:
	judge.shape.size.y = size[1]
	judge.position.y = 87 - size[1] / 2

func _process(delta: float) -> void:
	judge.shape.size.y = size[sprite.frame]
	judge.position.y = 87 - size[sprite.frame] / 2
