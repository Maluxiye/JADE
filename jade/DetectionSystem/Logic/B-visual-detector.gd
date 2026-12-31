# 脚本中文名：视觉感知盒
# 脚本类型：Logic
# 脚本作用：检查视觉采样点的视角和遮挡。
# 创建者：Maluxiye

class_name BVisualDetector
extends BPerceptionDetector

## 完整视角，单位为度，360 表示全向。
@export_range(0, 360) var fov_deg := 100.0
## 视线遮挡层，零表示不检查遮挡。
@export_flags_3d_physics var block_mask := 1


func _init() -> void:
	channel = &"visual"


func attenuation(point: Vector3, actor: Node) -> float:
	if not in_view(point, fov_deg) or not clear_path(point, actor, block_mask):
		return 0.0
	return 1.0
