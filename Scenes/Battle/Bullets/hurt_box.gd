# ============================================================================
# 文件：Scenes/Battle/Bullets/hurt_box.gd
# 作用：弹幕伤害判定区域（class_name：hurtbox）。
# 读码提示：BattlePlayerSoul.hit_judgment() 会在重叠 Area 中查找名字包含 hurtbox 的区域，并把 color 传给 on_hit()。
# 读码提示：只有父节点带 AnimatedSprite2D 且碰撞形状是 RectangleShape2D 时，才按动画帧调整判定高度；其它弹幕保持场景中配置的形状。
# ============================================================================
#
class_name hurtbox extends Area2D

@onready var judge: CollisionShape2D = $CollisionShape2D
var _sprite: AnimatedSprite2D = null
var _animated_rect: bool = false
var _last_frame: int = -1


# 伤害类型编号，默认 0；由具体弹幕在生成时设置。
var color : int = 0
var size := [3.0, 15.0, 16.0, 20.0, 18.0, 19.0, 17.0, 20.0, 21.0, 22.0, 21.0, 22.0, 23.0, 44.0, 103.0, 110.0, 136.0, 174.0]


# 缓存兄弟动画精灵和碰撞形状类型；不兼容的弹幕（如 CircleShape2D + Sprite2D）不参与逐帧改形状。
func _ready() -> void:
	var parent_node : Node = get_parent()
	if parent_node != null :
		var sprite_node : Node = parent_node.get_node_or_null("AnimatedSprite2D")
		if sprite_node is AnimatedSprite2D :
			_sprite = sprite_node as AnimatedSprite2D
	_animated_rect = judge != null and _sprite != null and judge.shape is RectangleShape2D
	if _animated_rect :
		_apply_frame()


# 逐帧检查动画帧是否变化，只在变化时更新判定框高度和中心位置。
func _process(_delta: float) -> void:
	if !_animated_rect or _sprite == null or judge == null :
		return
	if _sprite.frame != _last_frame :
		_apply_frame()


# 按当前动画帧查表设置矩形高度；帧号越界时夹到合法范围，防止数组越界。
func _apply_frame() -> void:
	if _sprite == null or judge == null or !(judge.shape is RectangleShape2D) :
		return
	var frame_index : int = clampi(_sprite.frame, 0, size.size() - 1)
	_last_frame = _sprite.frame
	var height : float = size[frame_index]
	var shape : RectangleShape2D = judge.shape as RectangleShape2D
	shape.size.y = height
	judge.position.y = 87.0 - height / 2.0
