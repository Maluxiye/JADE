# 脚本中文名：判定盒组件
# 脚本类型：Logic
# 脚本作用：校验多通道抑制申请并在解除或来源退出时回收凭证。
# 创建者：Maluxiye

class_name BDetectionComponent
extends Node3D

## 按通道名称索引本角色的判定盒。
var _channels: Dictionary[StringName, BDetectionChannel] = {}
## 以凭证对象为唯一键，保存实际申请者。
var _active: Dictionary[BSuppressionToken, Node] = {}
## 用于玩家脚步和落地的瞬时通道。
@onready var sound: BSoundArea = $SoundArea
## 保存姿态与身体部位的持续通道。
@onready var visual: BVisualArea = $VisualArea
## 由实际灯笼驱动的可选通道。
@onready var light: BLightArea = get_node_or_null("LightArea")


func _ready() -> void:
	for area in get_children():
		if area is BDetectionChannel:
			_channels[StringName(area.channel)] = area


func suppress_channels(source: Node, channels: Array[StringName], multiplier := 0.0) -> BSuppressionToken:
	if not is_instance_valid(source) or not source.is_inside_tree() or channels.is_empty() \
			or not is_finite(multiplier) or multiplier < 0.0 or multiplier > 1.0:
		push_error("抑制申请需要在场来源、非空通道和 0 到 1 之间的倍率。")
		return null
	for channel in channels:
		if not is_instance_valid(_channels.get(channel)):
			push_error("未知判定通道：%s，整次申请已拒绝。" % channel)
			return null
	# 先完成整组校验，再为本次申请创建独立凭证。
	var token := BSuppressionToken.new(source, channels, multiplier)
	_active[token] = source
	for channel in channels:
		_channels[channel].attach(token)
	if not source.tree_exiting.is_connected(_release_owner):
		source.tree_exiting.connect(_release_owner.bind(source))
	return token


func release(token: BSuppressionToken) -> void:
	if not _active.has(token):
		return
	# 使用内部登记的来源和通道清理，避免依赖调用方保留的数组。
	var source := _active[token]
	_active.erase(token)
	for area in _channels.values():
		if is_instance_valid(area):
			area.detach(token)
	if is_instance_valid(source) and not _active.values().has(source):
		source.tree_exiting.disconnect(_release_owner)


func _release_owner(source: Node) -> void:
	for token in _active.keys():
		if _active[token] == source:
			release(token)


func is_detection_enabled(channel: StringName) -> bool:
	# 未安装的可选通道不产生线索。
	var area: BDetectionChannel = _channels.get(channel)
	return is_instance_valid(area) and area.effective_strength() > 0.0


func _exit_tree() -> void:
	for token in _active.keys():
		release(token)
