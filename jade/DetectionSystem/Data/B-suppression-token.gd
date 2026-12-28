# 脚本中文名：感知抑制凭证
# 脚本类型：Data
# 脚本作用：记录单次申请的来源、通道及强度倍率。
# 创建者：Maluxiye

class_name BSuppressionToken
extends RefCounted

## 申请本次抑制的节点。
var source: Node
## 受影响的通道名称，创建时复制。
var channels: Array[StringName]
## 剩余强度比例，零为完全抑制。
var multiplier: float


func _init(origin: Node, names: Array[StringName], factor: float) -> void:
	source = origin
	channels = names.duplicate()
	multiplier = factor
