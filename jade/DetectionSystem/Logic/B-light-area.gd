# 脚本中文名：光源判定盒
# 脚本类型：Logic
# 脚本作用：按绑定灯笼的实时可见性、位置和亮度提供线索。
# 创建者：Maluxiye

class_name BLightArea
extends BDetectionChannel

## 由持有者指定的实际光源，未装备时无光源线索。
var lantern: Light3D


func effective_strength() -> float:
	if not is_instance_valid(lantern) or not lantern.is_visible_in_tree():
		return 0.0
	return super.effective_strength() * maxf(lantern.light_energy, 0.0)


func sample_position() -> Vector3:
	return lantern.global_position
