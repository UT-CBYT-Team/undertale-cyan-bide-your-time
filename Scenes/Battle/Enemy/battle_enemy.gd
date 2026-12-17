# ============================================================================
# 文件：Scenes/Battle/Enemy/battle_enemy.gd
# 作用：敌人数据容器（class_name：BattleEnemy）。
# 读码提示：只存放敌人属性与行动名称，战斗逻辑在其他节点中读取这些导出字段。
# ============================================================================
#
class_name BattleEnemy extends Node2D


# 敌人显示名。
@export var enemy_name : String = "Bamboo"
# 最大生命与当前生命（float）。
@export var enemy_maxhp : float = 100.0
@export var enemy_hp : float = 100.0
# 是否可被饶恕；battle_menu_info.load_mercy() 会扫描这个标记。
@export var can_spare : bool = true
# ACT 菜单可用的行动名称列表。
@export var enemy_action : Array[String] = ["查看"]
