# 脚本中文名：声音事件
# 脚本类型：Data
# 脚本作用：在发声瞬间固定声源线索供听者共享。
# 创建者：Maluxiye

class_name BSoundEvent
extends BClueRecord

func _init(emitter: Node3D, point: Vector3, value: float) -> void:
	super(emitter, &"sound", point, value)
