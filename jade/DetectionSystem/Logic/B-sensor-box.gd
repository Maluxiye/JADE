# 脚本中文名：空间盒基类
# 脚本类型：Logic
# 脚本作用：隔离碰撞形状并读取所属组件的有效开关和倍率。
# 创建者：Maluxiye

class_name BSensorBox
extends Area3D

## 组件内唯一的标识，留空时取首次登记的节点名。
@export var box_id: StringName
## 显式关闭时即使模式开启也不参与判定。
@export var enabled := true
## 由具体脚本指定的通道类型。
var channel: StringName
## 当前登记的组件，离场时清空。
var component: BBoxComponent
## 直属碰撞形状，首次入树时复制以隔离运行时修改。
var shape_node: CollisionShape3D


func _enter_tree() -> void:
	for child in get_children():
		if child is CollisionShape3D and child.shape != null:
			shape_node = child
			child.shape = child.shape.duplicate()
			return
	push_warning("%s 需要直属 CollisionShape3D 和形状资源" % name)


func factor() -> float:
	if not enabled or component == null or not is_inside_tree() or is_queued_for_deletion() \
			or not is_instance_valid(shape_node) or not shape_node.is_inside_tree() \
			or shape_node.disabled or shape_node.shape == null \
			or component.is_queued_for_deletion() or component.get_parent().is_queued_for_deletion():
		return 0.0
	return component.control.factor(box_id, channel)


func is_active() -> bool:
	return factor() > 0.0
