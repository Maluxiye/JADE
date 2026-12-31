# 脚本中文名：怪物线索决策
# 脚本类型：Logic
# 脚本作用：根据目标实时与历史线索选择追击、调查或放弃，仅在干预成功时要求退出。
# 创建者：Maluxiye

class_name BMonsterAI
extends Node

## 基础决策只表示意图，移动和攻击由具体怪物实现。
enum Decision { IDLE, INVESTIGATE, CHASE }

## 提供本怪物可获得的线索。
@export var perception: BPerceptionComponent:
	set(value):
		if perception == value:
			return
		if is_instance_valid(perception) and perception.sensed_event.is_connected(_remember):
			perception.sensed_event.disconnect(_remember)
		perception = value
		_latest = null
		_last_sound = null
		last_position = Vector3.ZERO
		if is_instance_valid(perception):
			perception.sensed_event.connect(_remember)
## 当前追踪的角色。
@export var target: BPlayer
## 最近一次确认的目标坐标，不随隐藏中的玩家移动。
var last_position := Vector3.ZERO
## 仅保存调查需要的最后一条线索，保留五秒。
var _latest: BSenseResult
## 白盒声音提示使用的最近一次命中。
var _last_sound: BSenseResult


func _remember(hit: BSenseResult) -> void:
	if hit == null or not is_instance_valid(target) or hit.target_id != target.get_instance_id():
		return
	if hit.channel == &"sound":
		_last_sound = hit
	if _latest == null or hit.timestamp >= _latest.timestamp:
		_latest = hit


func heard_recently() -> bool:
	return _last_sound != null and is_instance_valid(target) and _last_sound.target_id == target.get_instance_id() \
			and Time.get_ticks_usec() / 1000000.0 - _last_sound.timestamp < 0.5


func _physics_process(_delta: float) -> void:
	if is_instance_valid(perception) and is_instance_valid(target) and perception.is_inside_tree():
		for channel in [&"breath", &"light", &"visual"]:
			_remember(perception.current(target.get_instance_id(), channel))


func decide() -> Decision:
	if not is_instance_valid(perception) or not is_instance_valid(target) \
			or not perception.is_inside_tree() or not target.is_inside_tree():
		return Decision.IDLE
	# 视觉只在本轮有效时允许追击。
	var seen := perception.current(target.get_instance_id(), &"visual")
	if seen != null:
		_remember(seen)
		last_position = seen.position
		return Decision.CHASE
	if _latest == null or _latest.target_id != target.get_instance_id() \
			or Time.get_ticks_usec() / 1000000.0 - _latest.timestamp >= 5.0:
		return Decision.IDLE
	last_position = _latest.position
	return Decision.INVESTIGATE


func _exit_tree() -> void:
	perception = null


func intervene(spot: BHidingSpot, succeeded: bool, require_exit: bool) -> bool:
	if not succeeded or not require_exit or not is_instance_valid(spot) \
			or not is_instance_valid(target) or target.hiding_spot != spot:
		return false
	spot.force_exit()
	return true
