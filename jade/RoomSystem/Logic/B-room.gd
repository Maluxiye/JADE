# 脚本中文名：房间实例
# 脚本类型：Logic
# 脚本作用：校验手动摆放的房间组件并管理本次访问中的钥匙、出口锁与交互提示。
# 创建者：Maluxiye

class_name BRoom
extends Node3D

@export var player_spawn: Marker3D
@export var key: BRoomInteractable
@export var exit_door: BRoomInteractable
@export var extraction_point: BRoomInteractable

var _has_key := false


## 按房间类型检查出生点和交互组件，返回首个配置错误，校验通过时返回空字符串。
func get_setup_error(room_type: BRoomData.RoomType) -> String:
	if not is_instance_valid(player_spawn) or not is_ancestor_of(player_spawn):
		return "缺少房间内的出生点。"
	if not _has_component(key, BRoomInteractable.Action.PICKUP):
		return "缺少房间内的钥匙，或其交互类型错误。"
	if not _has_component(exit_door, BRoomInteractable.Action.OPEN_DOOR):
		return "缺少房间内的出口门，或其交互类型错误。"
	if room_type == BRoomData.RoomType.EXTRACTION or extraction_point != null:
		if not _has_component(extraction_point, BRoomInteractable.Action.EXTRACT):
			return "缺少房间内的撤离点，或其交互类型错误。"
		if room_type != BRoomData.RoomType.EXTRACTION:
			return "只有撤离房可以绑定撤离点。"
	return ""


## 开始一次新的房间访问，清除钥匙拾取状态并重新显示钥匙。
func reset_visit() -> void:
	_has_key = false
	key.show()


## 首次拾取本房钥匙时隐藏钥匙并解锁出口，重复拾取时返回失败。
func pick_up_key() -> bool:
	if _has_key:
		return false
	_has_key = true
	key.hide()
	return true


## 根据本次访问是否已拾取钥匙判断出口是否解锁。
func is_exit_unlocked() -> bool:
	return _has_key


## 根据交互目标和钥匙状态返回提示，没有适用提示时返回空字符串。
func get_prompt(target: BRoomInteractable) -> String:
	if target == key and not _has_key:
		return "拾取钥匙"
	if target == exit_door:
		if not _has_key:
			return "需要本房钥匙"
		return "继续探索"
	if extraction_point != null and target == extraction_point:
		return "撤离并结束本局"
	return ""


## 从可见、有提示且在交互距离内的目标中，返回距离视点最近且无遮挡的一个。
func get_interaction_target(
		origin: Vector3, player_rid: RID, collision_mask: int
) -> BRoomInteractable:
	var closest: BRoomInteractable
	var closest_distance := INF
	var candidates: Array[BRoomInteractable] = [key, exit_door, extraction_point]
	for target in candidates:
		if not is_instance_valid(target) or not target.is_visible_in_tree():
			continue
		if get_prompt(target).is_empty():
			continue
		var distance := origin.distance_squared_to(target.global_position)
		if distance >= closest_distance or distance > target.interaction_distance ** 2:
			continue
		if _is_obstructed(origin, target.global_position, player_rid, collision_mask):
			continue
		closest = target
		closest_distance = distance
	return closest


## 检查交互组件是否有效、属于当前房间且交互类型正确。
func _has_component(target: BRoomInteractable, action: BRoomInteractable.Action) -> bool:
	return is_instance_valid(target) and is_ancestor_of(target) and target.action == action


## 按指定碰撞层发射射线判断两点之间是否有障碍物，检测时排除玩家自身。
func _is_obstructed(origin: Vector3, endpoint: Vector3, player_rid: RID, mask: int) -> bool:
	if origin.is_equal_approx(endpoint):
		return false
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint, mask, [player_rid])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
