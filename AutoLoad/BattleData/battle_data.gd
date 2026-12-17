# ============================================================================
# 文件：AutoLoad/BattleData/battle_data.gd
# 作用：全局战斗状态机（Autoload：BattleData）。
# 读码提示：state 表示行动方（Player / Enemy），button_state 表示战斗菜单或回合阶段。
# 读码提示：button_state 的 setter 里有一个 0.01 秒的 await，写入后 state 的同步不是同帧立即完成。
# ============================================================================
#
extends Node


# 行动方导出属性：决定竞技场布局以及玩家灵魂是否可以操控。
@export_enum("Player", "Enemy") var state: String = "Player"


# 状态枚举：Button=主菜单；EnemyChoice/FightAim/FightAnim/ActChoice/ItemChoice/MercyChoice=子菜单；Dialog/EnemyDialog=对话；EnemyTurn=敌人回合。
# button_state 属性紧跟在枚举之后：setter 延迟 0.01 秒后设置 state（EnemyDialog/EnemyTurn 归为 Enemy，其余归为 Player），再写回 button_state。
@export_enum(\
	"Button",\
	"EnemyChoice",\
	"FightAim",\
	"FightAnim",\
	"ActChoice",\
	"ItemChoice",\
	"MercyChoice",\
	"Dialog",\
	"EnemyDialog",\
	"EnemyTurn",\
) var button_state: String = "Button" :
	set(value):
		await get_tree().create_timer(0.01).timeout
		if value == "EnemyDialog" or value == "EnemyTurn" :
			state = "Enemy"
		else:
			state = "Player"
		button_state = value
	get():
		return button_state


# 直接设置行动方 state（不经过 button_state 的 setter）。
func set_state(_state) -> void:
	state = _state


# 通过属性 setter 写入 button_state，并在 0.01 秒后把 state 同步为 Player 或 Enemy。
func set_button_state(_button_state) -> void:
	button_state = _button_state


# 返回当前行动方。
func get_state() -> String:
	return state


# 返回当前菜单/回合状态。
func get_button_state() -> String:
	return button_state
