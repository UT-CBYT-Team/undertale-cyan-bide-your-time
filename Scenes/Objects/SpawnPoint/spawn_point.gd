# ============================================================================
# 文件：Scenes/Objects/SpawnPoint/spawn_point.gd
# 作用：场景出生点（class_name：OverworldSpawnPoint，继承 Marker2D）。
# 读码提示：场景 _ready 时，只有与 SceneManager.spawn_id 相同的出生点才会放置玩家；没有现有玩家时实例化 Frisk 场景。
# ============================================================================
#
class_name OverworldSpawnPoint extends Marker2D


# 出生点编号；-1 与 SceneManager 的初始 spawn_id 相同，因此默认出生点会匹配。
@export var spawn_id : int = -1


const FRISK : PackedScene = preload("uid://reituwamy4me")


# 若本出生点编号匹配 SceneManager.spawn_id，就找到现有 Player 组节点，或等待一帧后实例化 FRISK 并加入当前场景，最后把玩家放到出生点位置。
func _ready() -> void:
	if SceneManager.spawn_id == spawn_id :
		var nodes : Array = get_tree().get_nodes_in_group("Player")
		var player_character : CharacterBody2D
		if nodes.is_empty() :
			player_character = FRISK.instantiate()
			await get_tree().process_frame
			get_tree().current_scene.add_child(player_character)
		else:
			player_character = nodes[0]
		
		player_character.global_position = global_position
		# 出生点编号只对本次进入生效，定位后复位，避免后续场景切换误匹配。
		SceneManager.spawn_id = -1

