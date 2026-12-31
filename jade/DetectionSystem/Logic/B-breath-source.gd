# 脚本中文名：气息判定盒
# 脚本类型：Logic
# 脚本作用：按当前呼吸状态提供气息。
# 创建者：Maluxiye

class_name BBreathSource
extends BDetectionArea

## 关闭后不提供气息，重新呼吸时继续应用当前效果。
@export var breathing := true


func _init() -> void:
	channel = &"breath"


func channel_power() -> float:
	return base_strength if breathing else 0.0
