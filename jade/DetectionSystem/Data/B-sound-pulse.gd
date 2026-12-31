# 脚本中文名：发声快照
# 脚本类型：Data
# 脚本作用：固定单次声音的编号、来源、坐标、时刻与强度。
# 创建者：Maluxiye

class_name BSoundPulse
extends RefCounted

## 每次发声独立编号，所有听者共享此编号。
var event_id := absi(get_instance_id())
## 发声对象实例编号。
var source_id: int
## 本次发声的判定盒标识。
var source_box_id: StringName
## 发声时世界坐标。
var position: Vector3
## 发声时刻，单位为启动后的秒。
var timestamp := Time.get_ticks_usec() / 1000000.0
## 已叠加声源侧效果的发声强度。
var power: float


func _init(actor: int, id: StringName, point: Vector3, value: float) -> void:
	source_id = actor
	source_box_id = id
	position = point
	power = value
