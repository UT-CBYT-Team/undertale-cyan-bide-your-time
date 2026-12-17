# ============================================================================
# 文件：Scenes/Battle/Battles/EncounterTest/encounter_test.gd
# 作用：测试用的遭遇战场景脚本，继承抽象类 Battle。
# 读码提示：它只实现了最小可运行接口：大多数事件直接通过 BattleData 把按钮状态恢复为 Button。
# ============================================================================
#
extends Battle


# 攻击即将开始时在 (320,160) 生成一次斩击动画。
func is_about_to_attack() -> void:
	new_slice_animation(Vector2(320, 160))


# 攻击进行中的空实现。
func is_attacking() -> void:
	pass


# 伤害数字弹窗的空实现。
func damage_popup() -> void:
	pass


# 攻击结算后把按钮状态切回 Button；参数 mode 目前只区分 -1 与 1 两个分支。
func after_dealing_damage(mode) -> void:
	match mode :
		-1:
			BattleData.set_button_state("Button")
		1:
			BattleData.set_button_state("Button")


# 敌人行动对话的测试实现：直接把状态切回 Button。
func enemy_action_dialog(_slot):
	BattleData.set_button_state("Button")


# 使用物品对话的测试实现：直接把状态切回 Button。
func item_dialog(_slot):
	BattleData.set_button_state("Button")


# 选择饶恕后的测试实现：直接把状态切回 Button。
func after_choosing_spare(can_spare):
	BattleData.set_button_state("Button")


# 选择逃跑后的测试实现：直接把状态切回 Button。
func after_choosing_flee():
	BattleData.set_button_state("Button")


# 战斗对话框结束信号的空回调。
func _on_battle_dialog_dialog_finished() -> void:
	pass


# 敌人对话框结束信号的空回调。
func _on_battle_enemy_dialog_dialog_finished() -> void:
	pass
