# 脚本中文名：隐藏点
# 脚本类型：Logic
# 脚本作用：处理进入、强制退出与卸载，独立回收躲藏的操作和感知凭证。
# 创建者：Maluxiye

class_name BHidingSpot
extends BGameInteractable

## 由本关布局选定的隐藏类型。
var type_id: StringName
## 可选的藏身脚底位置和观察朝向，未指定时保留原地躲藏。
@export var anchor: Marker3D
## 进入本点时抑制的通道，气息默认由玩家屏息控制。
@export var suppressed_channels: Array[StringName] = [&"visual", &"light", &"sound"]
## 只在本次躲藏有效的感知凭证。
var _suppression: BSuppressionToken
## 当前占用隐藏点的玩家。
var _player: BPlayer
## 只在本次躲藏有效的限制凭证。
var _restriction: BControlToken


func _ready() -> void:
	interacted.connect(try_enter)


func can_interact(player: BPlayer) -> bool:
	return super.can_interact(player) and _player == null and is_instance_valid(player) \
		and player.is_inside_tree() and player.is_node_ready() and player.control.hiding_rules != null and not player.is_queued_for_deletion() \
		and player.hiding_spot == null and player.can_perform(&"interact")


func try_enter(player: BPlayer) -> bool:
	if not can_interact(player) or not is_in_range(player.get_interaction_origin().global_position):
		return false
	_restriction = player.request_control(self, player.control.hiding_rules.blocked_actions())
	if _restriction == null:
		return false
	if not suppressed_channels.is_empty():
		if is_instance_valid(player.detection):
			_suppression = player.detection.suppress_channels(self, suppressed_channels)
		if _suppression == null:
			player.release_control(_restriction)
			_restriction = null
			return false
	_player = player
	player.tree_exiting.connect(force_exit)
	player.begin_hiding(self, anchor)
	return true


func leave(interrupted := false) -> void:
	if is_instance_valid(_player):
		_player.tree_exiting.disconnect(force_exit)
		if is_instance_valid(_player.detection):
			_player.detection.release(_suppression)
		_player.release_control(_restriction)
		_player.end_hiding(self, interrupted)
	_suppression = null
	_player = null
	_restriction = null


func force_exit() -> void:
	leave(true)


func _exit_tree() -> void:
	force_exit()
