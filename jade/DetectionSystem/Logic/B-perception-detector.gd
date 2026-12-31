# 脚本中文名：感知盒基类
# 脚本类型：Logic
# 脚本作用：按形状、距离和接收强度检查同类型线索。
# 创建者：Maluxiye

class_name BPerceptionDetector
extends BSensorBox

## 检测原点与朝向，留空使用盒子自身的负 Z 轴。
@export var origin: Node3D
## 最大距离（米），零表示仅由碰撞形状限距。
@export_range(0, 100, 0.1, "or_greater") var range_m := 0.0
## 最小接收强度，零仍要求正强度。
@export_range(0, 10, 0.001, "or_greater") var threshold := 0.0
## 基础灵敏度，非负值。
@export_range(0, 10, 0.01, "or_greater") var sensitivity := 1.0


func _enter_tree() -> void:
	super()
	if shape_node == null:
		return
	# 采样点必须落在感知体积内，仅支持可精确判断边界的基础形状。
	var shape := shape_node.shape
	if not (shape is SphereShape3D or shape is BoxShape3D or shape is CapsuleShape3D or shape is CylinderShape3D):
		push_warning("%s 请使用球体、盒体、胶囊体或圆柱体感知形状" % name)


func eye() -> Node3D:
	return origin if is_instance_valid(origin) and origin.is_inside_tree() else self


func in_range(point: Vector3) -> bool:
	if range_m > 0.0 and eye().global_position.distance_squared_to(point) > range_m * range_m:
		return false
	# 在形状局部空间精确检查采样点，避免边缘重叠导致越界。
	var p := shape_node.to_local(point)
	# 使用实际资源尺寸，因此运行时改半径也会生效。
	var shape := shape_node.shape
	if shape is SphereShape3D:
		return p.length_squared() <= shape.radius * shape.radius
	if shape is BoxShape3D:
		return AABB(-shape.size * 0.5, shape.size).has_point(p)
	if shape is CapsuleShape3D:
		p.y = maxf(0.0, absf(p.y) - shape.height * 0.5 + shape.radius)
		return p.length_squared() <= shape.radius * shape.radius
	if shape is CylinderShape3D:
		return absf(p.y) <= shape.height * 0.5 and p.x*p.x + p.z*p.z <= shape.radius*shape.radius
	return false


func in_view(point: Vector3, degrees: float) -> bool:
	# 指向采样点的单位向量，重合时允许检测。
	var direction := eye().global_position.direction_to(point)
	return direction.is_zero_approx() or degrees >= 360.0 \
			or -eye().global_basis.z.normalized().dot(direction) >= cos(deg_to_rad(degrees * 0.5))


func clear_path(point: Vector3, actor: Node, mask: int) -> bool:
	if mask == 0 or point.is_equal_approx(eye().global_position):
		return true
	# 排除双方自己的角色碰撞，射线仅检查指定实体层。
	var excluded: Array[RID] = []
	for body in [actor, component.get_parent()]:
		if body is CollisionObject3D:
			excluded.append(body.get_rid())
	# 射线起点在墙内也判定为遮挡。
	var query := PhysicsRayQueryParameters3D.create(eye().global_position, point, mask, excluded)
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func attenuation(_point: Vector3, _actor: Node) -> float:
	return 1.0


func receive(power: float, transmission: float) -> float:
	return BStrengthRule.received(power, BStrengthRule.scaled(sensitivity, factor()), transmission, threshold)


func evaluate(area: BDetectionArea, now: float, previous: BSenseResult) -> BSenseResult:
	if area.channel != channel or not is_active() or area.component == null:
		return null
	# 本轮按当前状态重新读取强度，即使双方都没有移动。
	var power := area.effective_strength()
	if power <= 0.0:
		return null
	# 在所有可见点中选取最强者，平局优先延续上轮。
	var best: BSenseResult
	# 只获取一次采样位置，确保同一轮使用同一组坐标。
	var samples := area.points()
	for i in samples.size():
		# 当前检测的世界位置。
		var point := samples[i]
		if not in_range(point):
			continue
		# 将距离、角度和遮挡结果纳入传播系数。
		var value := receive(power, attenuation(point, area.component.get_parent()))
		if value <= 0.0:
			continue
		# 先返回候选，由组件合并同一目标的多个部位。
		var result := BSenseResult.new(area.component.actor_id, channel, area.box_id, box_id, point, now, value, i)
		if result.preferred_to(best, previous):
			best = result
	return best
