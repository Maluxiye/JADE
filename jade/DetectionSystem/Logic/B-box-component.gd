# 脚本中文名：盒子组件基类
# 脚本类型：Logic
# 脚本作用：登记直属盒子并提供两侧一致的模式和效果接口。
# 创建者：Maluxiye

class_name BBoxComponent
extends Node3D

## 整组开关更新后报告旧模式和新模式，空名表示默认模式。
signal mode_changed(previous: StringName, current: StringName)

## 初始模式留空时所有盒子的基础开关默认开启。
@export var initial_mode: BModeProfile
## 可选的房间或测试区引用，仅与相同范围内的组件交互。
@export var scope: Node
## 每个组件持有独立的运行时控制器。
var control := BBoxController.new()
## 按稳定 ID 登记直属盒子，允许多个同类型实例。
var boxes: Dictionary[StringName, BSensorBox] = {}
## 挂载此组件的角色或机关实例 ID。
var actor_id: int


func _enter_tree() -> void:
	actor_id = get_parent().get_instance_id()
	control.profile = initial_mode
	child_entered_tree.connect(_register)
	child_exiting_tree.connect(_unregister)


func _exit_tree() -> void:
	child_entered_tree.disconnect(_register)
	child_exiting_tree.disconnect(_unregister)
	boxes.clear()
	control.clear()


func _accepts(_box: BSensorBox) -> bool:
	return false


func _register(child: Node) -> void:
	if not child is BSensorBox:
		return
	if not _accepts(child) or child.channel == &"":
		push_error("盒子与组件类型不匹配：%s" % child.name)
		return
	if child.box_id == &"":
		child.box_id = child.name
	if boxes.has(child.box_id):
		push_error("组件内盒子 ID 重复：%s" % child.box_id)
		return
	boxes[child.box_id] = child
	child.component = self


func _unregister(child: Node) -> void:
	if child is BSensorBox and child.component == self:
		boxes.erase(child.box_id)
		child.component = null


func mode_id() -> StringName:
	return control.profile.mode_id if control.profile != null else &""


func set_mode(profile: BModeProfile) -> void:
	if profile != null and profile.mode_id == &"":
		push_error("模式资源需要非空 mode_id")
		return
	# 同一模式不重置手动开关，也不重复通知。
	var previous := mode_id()
	if previous == (profile.mode_id if profile != null else &""):
		return
	control.profile = profile
	control.switches.clear()
	_changed()
	mode_changed.emit(previous, mode_id())


func set_box(id: StringName, on: bool) -> void:
	if boxes.has(id):
		control.switches[id] = on
		_changed()


func set_type(channel: StringName, on: bool) -> void:
	for box in boxes.values():
		if box.channel == channel:
			control.switches[box.box_id] = on
	_changed()


func set_stopped(value: bool) -> void:
	control.stopped = value
	_changed()


## 返回独立凭证，零表示失败。类型和 ID 均留空时对整个组件生效。
func apply(issuer: Node, multiplier: float, channel: StringName = &"", id: StringName = &"") -> int:
	if not is_inside_tree() or (id != &"" and not boxes.has(id)):
		return 0
	# 记录成功后刷新本组件的可用结果。
	var token := control.apply(issuer, multiplier, channel, id)
	if token != 0:
		_changed()
	return token


func release(token: int) -> void:
	control.release(token)


func _changed() -> void:
	pass
