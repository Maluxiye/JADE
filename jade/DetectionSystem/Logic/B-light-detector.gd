# 脚本中文名：光源感知盒
# 脚本类型：Logic
# 脚本作用：检查光源采样点的视角和遮挡。
# 创建者：Maluxiye

class_name BLightDetector
extends BPerceptionDetector

## 完整视角，单位为度，360 表示全向。
@export_range(0, 360) var fov_deg := 100.0
## 视线遮挡层，零表示不检查遮挡。
@export_flags_3d_physics var block_mask := 1
## 横轴为距离（米），纵轴为传播倍率，留空使用固定倍率一。
@export var falloff: Curve


func _init() -> void:
	channel = &"light"


func attenuation(point: Vector3, actor: Node) -> float:
	if not in_view(point, fov_deg) or not clear_path(point, actor, block_mask):
		return 0.0
	return falloff.sample(eye().global_position.distance_to(point)) if falloff != null else 1.0
