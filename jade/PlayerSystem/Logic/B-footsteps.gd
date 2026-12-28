# 脚本中文名：玩家脚步
# 脚本类型：Logic
# 脚本作用：根据有效步距和着地变化报告脚步与落地。
# 创建者：Maluxiye

class_name BFootsteps
extends Node

## 每走满一步时报告世界位置。
signal stepped(position: Vector3)
## 从空中落地时报告世界位置。
signal landed(position: Vector3)

## 触发一次脚步所需的米数。
@export_range(0.1, 4.0, 0.05) var stride := 1.6
## 未走满一步的累计距离，单位为米。
var _distance := 0.0


func update(result: BMotionResult) -> void:
	if result.landed:
		landed.emit(result.position)
	_distance += result.ground_distance
	while stride > 0.0 and _distance >= stride:
		_distance -= stride
		stepped.emit(result.position)


func reset() -> void:
	_distance = 0.0
