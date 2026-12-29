# 脚本中文名：隐藏点类型
# 脚本类型：Data
# 脚本作用：定义隐藏点的场景、显示名称和独立抑制通道。
# 创建者：Maluxiye

class_name BHidingType
extends Resource

## 可由隐藏点独立申请抑制的判定通道。
const CHANNELS := [&"visual", &"breath", &"sound", &"light"]

## 用于区分本关已抽取的类型。
@export var type_id: StringName
## 进入和退出提示中使用的名称。
@export var display_name: String
## 根节点须为可交互的隐藏点。
@export var scene: PackedScene
## 进入后完全抑制的通道，离开时只释放本次凭证。
@export var channels: Array[StringName] = [&"visual"]


func is_valid() -> bool:
	if type_id.is_empty() or display_name.is_empty() or channels.is_empty():
		return false
	for channel in channels:
		if channel not in CHANNELS:
			return false
	# 预检根节点和交互开关，防止保底抽中不可用的场景。
	var probe := create_spot()
	if probe == null:
		return false
	probe.free()
	return true


func create_spot() -> BHidingSpot:
	if scene == null or not scene.can_instantiate():
		return null
	# 场景可能误配为其他交互物，拒绝并回收无效实例。
	var instance := scene.instantiate()
	if not instance is BHidingSpot or not instance.interaction_enabled or not instance.visible:
		if instance != null:
			instance.free()
		return null
	# 为独立实例复制通道，避免改写共享配置。
	var spot := instance as BHidingSpot
	if not is_instance_valid(spot.anchor) or not spot.is_ancestor_of(spot.anchor):
		spot.free()
		push_error("隐藏类型 [%s] 缺少场景内的观察锚点 Anchor。" % type_id)
		return null
	spot.type_id = type_id
	spot.interaction_prompt = "躲进" + display_name
	spot.suppressed_channels = channels.duplicate()
	return spot
