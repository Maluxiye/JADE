# 脚本中文名：感知组件
# 脚本类型：Logic
# 脚本作用：汇总多个感知盒的持续结果并按次通知听觉命中。
# 创建者：Maluxiye

class_name BPerceptionComponent
extends BBoxComponent

## 同一目标某通道首次确认后发出，携带本轮最强命中。
signal detected(result: BSenseResult)
## 该目标指定通道最后一组匹配消失后报告对象编号与通道。
signal lost(target_id: int, channel: StringName)
## 每次有效发声仅通知一次，结果保留原发声位置和时刻。
signal sensed_event(event: BSenseResult)

## 按场景树枚举听者，精确过滤物理世界、范围和所属对象。
const LISTENERS := &"jade_box_listeners"
## 仅属于此观察者的持续结果表。
var _cache := BSenseCache.new()
## 通知期间禁止递归提交下一轮结果。
var _scanning := false


func _accepts(box: BSensorBox) -> bool:
	return box is BPerceptionDetector


func _enter_tree() -> void:
	super()
	add_to_group(LISTENERS)


func _exit_tree() -> void:
	remove_from_group(LISTENERS)
	_cache = BSenseCache.new()
	super()


func accepts_source(source: BBoxComponent) -> bool:
	return source != null and source.actor_id != actor_id and source.scope == scope \
			and source.get_world_3d() == get_world_3d() and not is_queued_for_deletion() \
			and not get_parent().is_queued_for_deletion()


func current(id: int, channel: StringName) -> BSenseResult:
	# 返回副本，外部修改不影响后续查询。
	var result := _cache.current(id, channel)
	if result == null:
		return null
	# 已离场对象不再是有效目标。
	var actor := instance_from_id(id) as Node
	if actor == null or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return null
	return result.snapshot()


func targets(channel: StringName) -> Array[int]:
	# 每个有效目标只列出一次。
	var ids: Array[int] = []
	for id in _cache.confirmed:
		if current(id, channel) != null:
			ids.append(id)
	return ids


func _physics_process(_delta: float) -> void:
	scan(Time.get_ticks_usec() / 1000000.0)


func _changed() -> void:
	if is_inside_tree() and is_node_ready():
		scan(Time.get_ticks_usec() / 1000000.0)


func scan(now: float) -> void:
	if _scanning or not is_inside_tree():
		return
	_scanning = true
	for detector: BPerceptionDetector in boxes.values():
		if detector is BSoundDetector or not detector.monitoring or not detector.is_active():
			continue
		for area in detector.get_overlapping_areas():
			if not area is BDetectionArea or area.channel != detector.channel or not accepts_source(area.component):
				continue
			if (area.collision_layer & detector.collision_mask) == 0:
				continue
			# 同一目标由不同感知盒接替时继续使用同一条记录。
			var old := _cache.current(area.component.actor_id, detector.channel)
			_cache.offer(detector.evaluate(area, now, old))
	# 所有结果一起提交，信号回调可直接查询新状态。
	var previous := _cache.commit()
	for id in previous:
		for kind in previous[id]:
			if _cache.current(id, kind) == null:
				lost.emit(id, kind)
	for id in _cache.confirmed:
		for kind in _cache.confirmed[id]:
			if not previous.get(id, {}).has(kind):
				detected.emit(_cache.current(id, kind).snapshot())
	_scanning = false


func hear(event: BSoundPulse, layer: int) -> BSenseResult:
	# 每次发声只调用一次，耳朵间不共享历史。
	var best: BSenseResult
	for box in boxes.values():
		if box is BSoundDetector:
			# 同一声音只挑最强命中。
			var hit: BSenseResult = box.hear(event, layer)
			if hit != null and hit.preferred_to(best):
				best = hit
	return best
