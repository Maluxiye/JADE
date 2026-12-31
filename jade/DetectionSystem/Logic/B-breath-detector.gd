# 脚本中文名：气息感知盒
# 脚本类型：Logic
# 脚本作用：按全向或定向范围和距离衰减检测呼吸点。
# 创建者：Maluxiye

class_name BBreathDetector
extends BPerceptionDetector

## 全向检测时忽略朝向。
@export var omnidirectional := true
## 定向检测的完整视角，单位为度。
@export_range(0, 360) var fov_deg := 100.0


func _init() -> void:
	channel = &"breath"
	threshold = 0.11


func attenuation(point: Vector3, _actor: Node) -> float:
	if not omnidirectional and not in_view(point, fov_deg):
		return 0.0
	return 1.0 / (1.0 + eye().global_position.distance_to(point))
