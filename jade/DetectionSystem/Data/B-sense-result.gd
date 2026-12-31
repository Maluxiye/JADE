# 脚本中文名：感知结果
# 脚本类型：Data
# 脚本作用：按值保存单次确认的来源、感知盒、位置和接收强度。
# 创建者：Maluxiye

class_name BSenseResult
extends RefCounted

## 线索所属对象实例 ID。
var target_id: int
## 固定类型，用于隔离不同通道的结果。
var channel: StringName
## 命中的判定盒 ID。
var source_box_id: StringName
## 确认线索的感知盒 ID。
var detector_id: StringName
## 采样点在判定盒内的序号，用于同强度接替。
var point_index: int
## 确认时的世界坐标，声音取发声位置。
var position: Vector3
## 采样或发声时刻，单位为启动后的秒。
var timestamp: float
## 经过传播和灵敏度修正的接收值。
var strength: float
## 瞬时事件唯一编号，持续线索为零。
var event_id: int


func _init(actor: int, kind: StringName, source: StringName, detector: StringName,
		point: Vector3, time: float, value: float, index := 0, event := 0) -> void:
	target_id = actor
	channel = kind
	source_box_id = source
	detector_id = detector
	position = point
	timestamp = time
	strength = value
	point_index = index
	event_id = event


func snapshot() -> BSenseResult:
	return BSenseResult.new(target_id, channel, source_box_id, detector_id,
			position, timestamp, strength, point_index, event_id)


func same_pair(other: BSenseResult) -> bool:
	return other != null and other.detector_id == detector_id \
			and other.source_box_id == source_box_id and other.point_index == point_index


func preferred_to(other: BSenseResult, previous: BSenseResult = null) -> bool:
	if other == null or strength != other.strength:
		return other == null or strength > other.strength
	if same_pair(previous) != other.same_pair(previous):
		return same_pair(previous)
	if source_box_id != other.source_box_id:
		return String(source_box_id) < String(other.source_box_id)
	if detector_id != other.detector_id:
		return String(detector_id) < String(other.detector_id)
	return point_index < other.point_index
