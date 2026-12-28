# 脚本中文名：交互管理器
# 脚本类型：Manager
# 脚本作用：从玩家视点筛选交互目标并提交交互请求。
# 创建者：Maluxiye

class_name BInteractionManager
extends Node

## 控制该管理器是否为玩家查找交互目标。
@export var interaction_enabled := true
## 指定哪些物理层上的碰撞体会阻挡交互视线。
@export_flags_3d_physics var obstruction_mask: int = 1
## 视线与目标方向的最大夹角，180 度沿用全方向交互。
@export_range(0, 180, 1) var max_view_angle := 180.0


## 每次按键重新选择目标，避免复用已离开范围或已卸载的交互点。
func try_interact(player: BPlayer, view: Node3D) -> void:
	# 本次按键要触发的交互点。
	var target := get_interaction_target(player, view)
	if target != null:
		target.interact(player)


func get_interaction_prompt(player: BPlayer, view: Node3D) -> String:
	# 用于生成当前屏幕提示的交互点。
	var target := get_interaction_target(player, view)
	return target.get_prompt(player) if target != null else ""


## 在物理帧内查询同一世界的目标，优先级相同时选择最近的可见目标。
func get_interaction_target(player: BPlayer, view: Node3D) -> BGameInteractable:
	if not interaction_enabled or not is_inside_tree():
		return null
	if not is_instance_valid(player) or not is_instance_valid(view) or not view.is_inside_tree():
		return null
	if not player.can_perform(&"interact"):
		return null
	# 视点的世界坐标，用作测距和遮挡检测的起点。
	var origin := view.global_position
	# 视点朝向的单位向量，用于判断目标是否在视角范围内。
	var forward := -view.global_basis.z.normalized()
	# 最大夹角对应的余弦值，方向点积低于此值时排除目标。
	var min_dot := cos(deg_to_rad(max_view_angle))
	# 目前通过筛选且优先级最高的交互点。
	var best: BGameInteractable
	# 当前最佳目标的距离平方，用于比较同优先级的目标。
	var best_distance := INF
	for node in get_tree().get_nodes_in_group(BGameInteractable.GROUP):
		# 从分组中取出的待检查交互点。
		var target := node as BGameInteractable
		if target == null or target.get_world_3d() != view.get_world_3d():
			continue
		if not target.is_in_range(origin) or not target.can_interact(player):
			continue
		# 从视点指向交互点的位移向量。
		var offset := target.global_position - origin
		# 视点到候选点的距离平方，比较远近时无需开方。
		var distance := offset.length_squared()
		if best != null:
			if target.interaction_priority < best.interaction_priority:
				continue
			if target.interaction_priority == best.interaction_priority and distance >= best_distance:
				continue
		if max_view_angle < 180.0 and not offset.is_zero_approx():
			if forward.dot(offset.normalized()) < min_dot:
				continue
		if target.get_prompt(player).is_empty() or _is_obstructed(origin, target, player):
			continue
		best = target
		best_distance = distance
	return best


func _is_obstructed(origin: Vector3, target: BGameInteractable, player: BPlayer) -> bool:
	if origin.is_equal_approx(target.global_position):
		return false
	# 射线忽略的碰撞体列表，包含玩家和目标指定的自身碰撞体。
	var excluded: Array[RID] = [player.get_rid()]
	if is_instance_valid(target.interaction_body):
		excluded.append(target.interaction_body.get_rid())
	# 从视点射向目标的查询参数，用于检测沿途遮挡。
	var query := PhysicsRayQueryParameters3D.create(
		origin, target.global_position, obstruction_mask, excluded
	)
	return not target.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
