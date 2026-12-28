# 脚本中文名：隐藏点
# 脚本类型：Logic
# 脚本作用：处理玩家进入与离开隐藏点并管理本点的操作限制。
# 创建者：Maluxiye

class_name BHidingSpot
extends BGameInteractable

## 躲藏期间禁止的动作，可添加 look 限制转向。
@export var blocked_actions: Array[StringName] = [&"move", &"interact"]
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
		and player.hiding_spot == null and player.can_perform(&"interact")


func try_enter(player: BPlayer) -> bool:
	if not can_interact(player) or not is_in_range(player.get_interaction_origin().global_position):
		return false
	_restriction = player.request_control(self, blocked_actions)
	if _restriction == null:
		return false
	if is_instance_valid(player.detection) and not suppressed_channels.is_empty():
		_suppression = player.detection.suppress_channels(self, suppressed_channels)
		if _suppression == null:
			player.release_control(_restriction)
			_restriction = null
			return false
	_player = player
	player.hiding_spot = self
	player.tree_exiting.connect(leave)
	return true


func leave() -> void:
	if is_instance_valid(_player):
		_player.tree_exiting.disconnect(leave)
		_player.hiding_spot = null
		if is_instance_valid(_player.detection):
			_player.detection.release(_suppression)
		_player.release_control(_restriction)
	_suppression = null
	_player = null
	_restriction = null


func _exit_tree() -> void:
	leave()
