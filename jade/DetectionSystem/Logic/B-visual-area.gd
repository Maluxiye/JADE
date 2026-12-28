# 脚本中文名：视觉判定盒
# 脚本类型：Logic
# 脚本作用：按角色姿态提供当前可见的身体采样点。
# 创建者：Maluxiye

class_name BVisualArea
extends BDetectionChannel

## 当前行为姿态，供感知组件扩展筛选规则。
var posture: StringName = &"idle"


func visible_points() -> Array[Vector3]:
	# 按头部、躯干顺序提供候选位置，接收者继续检查遮挡。
	var points: Array[Vector3] = []
	if effective_strength() > 0.0:
		for part in get_children():
			if part is Marker3D and part.is_visible_in_tree():
				points.append(part.global_position)
	return points
