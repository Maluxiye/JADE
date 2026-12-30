# 脚本中文名：怪物感知组件
# 脚本类型：Logic
# 脚本作用：复查重叠目标、筛选视觉及听觉并分别保留实时与历史线索。
# 创建者：Maluxiye

class_name BMonsterPerception
extends Area3D

## 房间分发器查找接收者所用的组。
const LISTENERS := &"detection_listeners"

## 本怪物具备的感知能力，可只保留视觉等部分通道。
@export var sensed_channels: Array[StringName] = [&"visual", &"breath", &"light", &"sound"]
## 正前方完整视角，单位为度。
@export_range(0.0, 360.0) var field_of_view := 100.0
## 各身体采样点允许的最远距离（米），0 表示只受感知盒限制。
@export_range(0.0, 50.0, 0.1, "or_greater") var visual_range := 0.0
## 视线会被这些物理层的实体遮挡。
@export_flags_3d_physics var occlusion_mask := 1
## 按距离衰减后仍可听见的最低强度。
@export_range(0.0, 1.0, 0.01) var hearing_threshold := 0.1
## 按距离衰减后仍可感知的最低气息强度。
@export_range(0.0, 1.0, 0.01) var breath_threshold := 0.2
## 记录保留时长，单位为毫秒。
@export_range(1, 60000, 1, "or_greater") var lifetime_ms := 5000
## 按目标编号和通道保存本次物理采样的位置。
var _live: Dictionary[int, Dictionary] = {}
## 按确认顺序保存有效的独立线索。
var _history: Array[BClueRecord] = []
## 最迟下次批量清理时间，单位为毫秒。主动读取历史时立即清理。
var _next_cleanup_ms := 0


func _enter_tree() -> void:
	add_to_group(LISTENERS)
	collision_layer = 0
	collision_mask = BDetectionChannel.LAYER


func _exit_tree() -> void:
	remove_from_group(LISTENERS)
	_live.clear()
	_history.clear()


func _physics_process(_delta: float) -> void:
	_live.clear()
	if Time.get_ticks_msec() >= _next_cleanup_ms:
		_prune()
	for area in get_overlapping_areas():
		if area is BDetectionChannel and area.channel != "sound" and area.channel in sensed_channels:
			_confirm(area)


func _confirm(area: BDetectionChannel) -> void:
	# 保持重叠时也按当前凭证和基础条件重新判定。
	var strength := area.effective_strength()
	if strength <= 0.0:
		return
	if area is BVisualArea:
		for point in area.visible_points():
			if _can_see(point, area.target):
				_record(area, point, strength)
				break
		return
	# 气息依据距离筛选，灯光可独立于身体视觉提供位置。
	var point := area.sample_position()
	if area.channel == "breath" and _attenuated(strength, point, global_position) < breath_threshold:
		return
	_record(area, point, strength)


func _can_see(point: Vector3, target: Node3D) -> bool:
	if visual_range > 0.0 and global_position.distance_squared_to(point) > visual_range * visual_range:
		return false
	# 先按视锥筛选，再检查眼睛到身体部位之间的遮挡。
	var direction := global_position.direction_to(point)
	if -global_basis.z.normalized().dot(direction) < cos(deg_to_rad(field_of_view * 0.5)):
		return false
	# 自身和被观察角色的身体不作为障碍物。
	var excluded: Array[RID] = []
	for body in [get_parent(), target]:
		if body is CollisionObject3D:
			excluded.append(body.get_rid())
	# 仅检查实体，不让其他感知区域挡住视线。
	var ray := PhysicsRayQueryParameters3D.create(global_position, point, occlusion_mask, excluded)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _record(area: BDetectionChannel, point: Vector3, strength: float) -> void:
	# 实时感知只更新该目标本次通过确认的通道。
	var clue := BClueRecord.new(area.target, area.channel, point, strength)
	if not _live.has(clue.target_id):
		_live[clue.target_id] = {}
	_live[clue.target_id][clue.channel] = point
	_history.append(clue)


func _attenuated(strength: float, point: Vector3, receiver: Vector3) -> float:
	return strength / (1.0 + receiver.distance_to(point))


func receive(event: BSoundEvent, listener_position: Vector3) -> void:
	if &"sound" in sensed_channels and _attenuated(event.strength, event.position, listener_position) >= hearing_threshold:
		_history.append(event)


func current(target: Node3D, channel: StringName) -> Variant:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return null
	return _live.get(target.get_instance_id(), {}).get(channel)


func _prune() -> void:
	# 延迟声音的时间可能早于已入列的持续线索。
	var now := Time.get_ticks_msec()
	_next_cleanup_ms = now + 500
	_history = _history.filter(func(record: BClueRecord): return not record.expired(now, lifetime_ms))


func recent() -> Array[BClueRecord]:
	_prune()
	return _history.duplicate()
