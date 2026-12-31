# 脚本中文名：视觉判定盒（新版）
# 脚本类型：Logic
# 脚本作用：提供身体部位的可见采样点。
# 创建者：Maluxiye

class_name BVisualSource
extends BDetectionArea

## 多点采样使用的节点，留空则按盒子原点采样。
@export var samples: Array[Node3D] = []


func _init() -> void:
	channel = &"visual"


func points() -> Array[Vector3]:
	if samples.is_empty():
		return super.points()
	# 隐藏或已离场的采样点不提供视觉线索。
	var visible_points: Array[Vector3] = []
	for point in samples:
		if is_instance_valid(point) and point.is_visible_in_tree():
			visible_points.append(point.global_position)
	return visible_points
