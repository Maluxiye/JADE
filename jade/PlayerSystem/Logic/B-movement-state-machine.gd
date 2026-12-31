# 脚本中文名：移动状态机
# 脚本类型：Logic
# 脚本作用：切换移动状态节点并在走跑之间保留连续步距。
# 创建者：Maluxiye

class_name BMovementStateMachine
extends BStateMachine

## 互斥的主动移动模式。
enum Mode { IDLE, WALK, RUN }
## 当前帧采用的移动模式。
var mode: Mode:
	get:
		return _states.find_key(current_state) if current_state != null else Mode.IDLE
## 当前生效的移动配置和表现节点。
var active_state: BMovementState:
	get:
		return current_state as BMovementState
## 连续行进的有效地面距离，单位为米，停步时归零。
var _distance := 0.0
## 按模式绑定状态，调整场景树顺序不影响切换。
@onready var _states: Dictionary[Mode, BMovementState] = {
	Mode.IDLE: $Idle,
	Mode.WALK: $Walk,
	Mode.RUN: $Run,
}


func _ready() -> void:
	reset()


func reset() -> void:
	_distance = 0.0
	switch_to(_states[Mode.IDLE])


func wants_run(intent: BPlayerIntent, can_run: bool) -> bool:
	return not intent.direction.is_zero_approx() and intent.run_held and can_run


func decide(intent: BPlayerIntent, can_run: bool) -> Mode:
	if intent.direction.is_zero_approx():
		switch_to(_states[Mode.IDLE])
	elif wants_run(intent, can_run):
		switch_to(_states[Mode.RUN])
	else:
		switch_to(_states[Mode.WALK])
	return mode


func advance_bob(ground_distance: float) -> float:
	if ground_distance <= 0.0001:
		_distance = 0.0
		return 0.0
	_distance += ground_distance
	return active_state.bob_offset(_distance)
