# ============================================================================
# 文件：Scenes/Battle/Camera/battle_camera.gd
# 作用：战斗镜头（class_name：BattleCamera），负责受击震屏。
# 读码提示：基础位置固定在 (320,240)；震屏期间每帧按 shake_range 递减 shake_num，并在 ±shake_num 范围随机抖动。
# ============================================================================
#
class_name BattleCamera extends Camera2D


var shake_num : float = 0.0
var shake_range : float = 0.0
var shake_pos : Vector2 = Vector2(0, 0)
var offset_pos : Vector2 = Vector2(0, 0)

# 加入 BattleCamera 组并把自己设为当前 Camera2D（灵魂受击时按组查找镜头）。
func _ready():
	add_to_group("BattleCamera")
	make_current()


# 若 shake_num > 0，就按时间递减（保持 60 FPS 下的原衰减速度）并按剩余强度随机偏移镜头位置；否则把位置重置回 (320,240)。
func _process(delta):
	shake_num = maxf(shake_num, 0.0)
	if shake_num > 0.0 :
		shake_num = maxf(0.0, shake_num - shake_range * delta * 60.0)
		shake_pos.x = randf_range(-shake_num, shake_num)
		shake_pos.y = randf_range(-shake_num, shake_num)
		position.x = offset_pos.x + shake_pos.x
		position.y = offset_pos.y + shake_pos.y
	else:
		shake_pos = Vector2(0, 0)
		position = Vector2(320, 240)
	

# 开始一次震屏：设置初始强度 num、每帧衰减量 range，并记录基准位置 (320,240)。
func ShakeScreen(num, range):
	shake_num = num
	shake_range = range
	offset_pos = Vector2(320, 240)
