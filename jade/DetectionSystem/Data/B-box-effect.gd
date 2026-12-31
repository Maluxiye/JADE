# 脚本中文名：盒子效果
# 脚本类型：Data
# 脚本作用：记录一次效果的来源编号、作用范围和强度倍率。
# 创建者：Maluxiye

class_name BBoxEffect
extends RefCounted

## 效果来源的实例编号，用于离场清理。
var issuer_id: int
## 仅匹配该盒子，空标识表示不限制。
var box_id: StringName
## 仅匹配该类型，空标识表示不限制。
var channel: StringName
## 非负有限倍率，零抑制，超过一增强。
var multiplier: float


func _init(source_id: int, value: float, kind: StringName, id: StringName) -> void:
	issuer_id = source_id
	multiplier = value
	channel = kind
	box_id = id


func matches(id: StringName, kind: StringName) -> bool:
	return (box_id == &"" or id == box_id) and (channel == &"" or channel == kind)


func on_exit(remove: Callable) -> void:
	remove.call(get_instance_id())
