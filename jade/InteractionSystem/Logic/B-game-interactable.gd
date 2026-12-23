# 脚本中文名：游戏交互点
# 脚本类型：Logic
# 脚本作用：定义交互提示、距离、优先级和可用条件，向所属对象发出交互请求。
# 创建者：Maluxiye

class_name BGameInteractable
extends Marker3D

signal interacted(player: BPlayer)

## 交互管理器查找场景中所有交互点时使用的分组名。
const GROUP := &"game_interactables"

## 玩家选中此交互点时显示的操作提示。
@export var interaction_prompt := "交互"
## 相机到交互点允许的最大距离，单位为米。
@export_range(0.1, 20.0, 0.1, "or_greater") var interaction_distance := 2.0
## 控制此交互点是否接受交互请求。
@export var interaction_enabled := true
## 多个交互点同时可用时，数值越大越优先。
@export var interaction_priority := 0
## 交互点位于物体碰撞体内部时，可指定射线应忽略的自身碰撞体。
@export var interaction_body: CollisionObject3D


func _enter_tree() -> void:
	add_to_group(GROUP)


## 子类可按玩家状态补充判定。
func can_interact(_player: BPlayer) -> bool:
	return interaction_enabled and is_visible_in_tree() and not is_queued_for_deletion()


func get_prompt(_player: BPlayer) -> String:
	return interaction_prompt


func is_in_range(origin: Vector3) -> bool:
	return origin.distance_squared_to(global_position) <= interaction_distance ** 2


func interact(player: BPlayer) -> void:
	if can_interact(player):
		interacted.emit(player)
