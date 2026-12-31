# 脚本中文名：光源判定盒（新版）
# 脚本类型：Logic
# 脚本作用：按灯具实际的世界位置和可见亮度提供线索。
# 创建者：Maluxiye

class_name BLightSource
extends BDetectionArea

## 对应的实际灯具，未绑定、离场或熄灭时没有输出。
@export var lamp: Light3D


func _init() -> void:
	channel = &"light"


func channel_power() -> float:
	if not is_instance_valid(lamp) or not lamp.is_visible_in_tree():
		return 0.0
	return BStrengthRule.scaled(base_strength, lamp.light_energy)


func origin() -> Vector3:
	return lamp.global_position if is_instance_valid(lamp) and lamp.is_inside_tree() else super.origin()
