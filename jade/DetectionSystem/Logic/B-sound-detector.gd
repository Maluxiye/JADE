# 脚本中文名：声音感知盒
# 脚本类型：Logic
# 脚本作用：在发声瞬间按听者当前位置和状态检查声音。
# 创建者：Maluxiye

class_name BSoundDetector
extends BPerceptionDetector

## 距离（米）到传播倍率的曲线，留空时取一除以一加距离。
@export var falloff: Curve


func _init() -> void:
	channel = &"sound"
	threshold = 0.1


func hear(event: BSoundPulse, layer: int) -> BSenseResult:
	if not monitoring or (collision_mask & layer) == 0 or not is_active() or not in_range(event.position):
		return null
	# 听者和声源均取发声时的位置，不依赖上一帧的重叠列表。
	var distance := eye().global_position.distance_to(event.position)
	# 距离传播与本机灵敏度共同决定能否听到。
	var value := receive(event.power, falloff.sample(distance) if falloff != null else 1.0 / (1.0 + distance))
	if value <= 0.0:
		return null
	return BSenseResult.new(event.source_id, channel, event.source_box_id, box_id,
			event.position, event.timestamp, value, 0, event.event_id)
