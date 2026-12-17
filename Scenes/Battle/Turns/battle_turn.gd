# ============================================================================
# 文件：Scenes/Battle/Turns/battle_turn.gd
# 作用：回合脚本的占位子类（class_name：BattleTurn，继承 BattleTurnBase）。
# 读码提示：三个回合钩子都是空实现；新建具体回合时可以继承 BattleTurn 并重写它们。
# ============================================================================
#
class_name BattleTurn extends BattleTurnBase


# 回合对话钩子：原实现为空。
func turn_dialog():
	pass


# 回合开始钩子：原实现为空。
func turn_start():
	pass


# 回合逐帧钩子：原实现为空。
func turn_process(_delta):
	pass
