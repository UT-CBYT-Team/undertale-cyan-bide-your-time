# ============================================================================
# 文件：Scenes/Battle/Enemy/Lumi/lumi_enemy.gd
# 作用：示例敌人 LUMI。BattleEnemy 本身只保存数据，这个子类额外负责显示：
#       漂浮、呼吸缩放、受击闪红和战败变暗。
# ============================================================================
class_name LumiEnemy
extends BattleEnemy


@onready var sprite : Sprite2D = $Sprite2D

var _time : float = 0.0
var _flash_time : float = 0.0
var _defeated : bool = false


# 初始化动画时间和少量缺省数据，方便把场景当作独立资源复用。
func _ready() -> void:
	_time = randf() * TAU
	if enemy_name.is_empty() :
		enemy_name = "LUMI"
	if enemy_action.is_empty() :
		enemy_action.assign(["Check", "Sing", "Reason"])


# 每帧更新敌人的表现；伤害数值和战斗逻辑仍在遭遇战脚本里处理。
func _process(delta : float) -> void:
	if !is_instance_valid(sprite) :
		return
	_time += delta
	if _flash_time > 0.0 :
		_flash_time -= delta
		sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
	elif _defeated :
		sprite.modulate = Color(0.35, 0.42, 0.58, 0.55)
	else :
		sprite.modulate = Color.WHITE
	if !_defeated :
		sprite.position.y = sin(_time * 2.0) * 4.0
		sprite.rotation_degrees = sin(_time * 1.3) * 2.0
		sprite.scale = Vector2.ONE * (1.0 + sin(_time * 3.0) * 0.012)


# 被 FIGHT 命中时调用：让精灵短暂闪红。
func flash_hit() -> void:
	_flash_time = 0.16


# 敌人 HP 归零时调用：停止漂浮并变暗，作为“被击败”的视觉反馈。
func set_defeated() -> void:
	_defeated = true
	if is_instance_valid(sprite) :
		sprite.position.y = 0.0
		sprite.rotation_degrees = 0.0
		sprite.scale = Vector2.ONE
