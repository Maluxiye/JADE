# 脚本中文名：感知线索记录
# 脚本类型：Data
# 脚本作用：保存感知时的目标标识、位置、时刻和强度。
# 创建者：Maluxiye

class_name BClueRecord
extends RefCounted

## 目标实例编号，即使目标离树也能区分来源。
var target_id: int
## 获取本条线索的通道。
var channel: StringName
## 确认时的世界坐标。
var position: Vector3
## 自程序启动以来的毫秒数。
var time_ms: int
## 经过来源抑制后的有效强度。
var strength: float


func _init(target: Node3D, kind: StringName, point: Vector3, value: float) -> void:
	target_id = target.get_instance_id()
	channel = kind
	position = point
	time_ms = Time.get_ticks_msec()
	strength = value


func expired(now_ms: int, lifetime_ms: int) -> bool:
	return now_ms - time_ms >= lifetime_ms
