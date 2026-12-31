# 脚本中文名：判定组件（新版）
# 脚本类型：Logic
# 脚本作用：管理可被检测的盒子并在发声时先采样全部听者再通知。
# 创建者：Maluxiye

class_name BDetectionComponent
extends BBoxComponent

func _accepts(box: BSensorBox) -> bool:
	return box is BDetectionArea


func active_areas(channel: StringName) -> Array[BDetectionArea]:
	# 同类型可有多个发声部位或其他线索来源。
	var result: Array[BDetectionArea] = []
	for area: BDetectionArea in boxes.values():
		if area.channel == channel and area.effective_strength() > 0.0:
			result.append(area)
	return result


func publish(event: BSoundPulse, layer: int) -> void:
	# 先固定所有听者的命中，避免首位听者的回调影响其余听者。
	var hits: Dictionary[BPerceptionComponent, BSenseResult] = {}
	for listener: BPerceptionComponent in get_tree().get_nodes_in_group(BPerceptionComponent.LISTENERS):
		if not listener.accepts_source(self):
			continue
		# 同一听者的多个听觉盒只保留最强的一次命中。
		var hit := listener.hear(event, layer)
		if hit != null:
			hits[listener] = hit
	for listener in hits:
		if is_instance_valid(listener) and listener.is_inside_tree() and not listener.is_queued_for_deletion():
			listener.sensed_event.emit(hits[listener])
