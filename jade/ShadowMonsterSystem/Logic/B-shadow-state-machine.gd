# 脚本中文名：影子怪物状态机
# 脚本类型：Logic
# 脚本作用：依据感知与攻击进度切换五个状态节点并调度当前行动。
# 创建者：Maluxiye

class_name BShadowStateMachine
extends Node3D

## 状态编号供读数与锁定判定使用，等候仍属于对应追踪状态。
enum State { PATROL, RETURN, BREATH, VISUAL, ATTACK }

## 当前状态编号，未绑定目标时复位到巡逻且不启用表现。
var state := State.PATROL
## 实际执行行动的节点，清理目标时为空。
var active_state: BShadowState
## 身体视觉优先级最高，退出视觉追踪后仍可更新。
@onready var visual: BShadowClue = $VisualTrack.clue
## 视觉追踪和攻击期间也持续更新的气息记录。
@onready var breath: BShadowClue = $BreathTrack.clue
## 负责近身攻击起手、命中和收招。
@onready var attack: BShadowAttack = $Attack
## 按状态编号绑定节点，编辑器调整子节点顺序不影响决策。
@onready var _states: Dictionary[State, BShadowState] = {
	State.PATROL: $Patrol,
	State.RETURN: $Return,
	State.BREATH: $BreathTrack,
	State.VISUAL: $VisualTrack,
	State.ATTACK: attack,
}


func tick(target: BPlayer, seen: bool, movement: BShadowMovement, dt: float, now_ms: int) -> void:
	# 先选定状态，只有发生切换才退出旧节点、进入新节点。
	var next := _choose(target, seen, movement.at_home(), dt, now_ms)
	if active_state != _states[next]:
		if active_state != null:
			active_state.leave()
		state = next
		active_state = _states[next]
		active_state.enter()
	active_state.move(movement, dt)


func _choose(target: BPlayer, seen: bool, home: bool, dt: float, now_ms: int) -> State:
	if state == State.ATTACK:
		if not attack.advance(dt, target, seen):
			return State.ATTACK
	elif attack.try_start(target, seen):
		return State.ATTACK
	if visual.is_valid(now_ms):
		return State.VISUAL
	if breath.is_valid(now_ms):
		return State.BREATH
	return State.PATROL if state == State.PATROL or home else State.RETURN


func is_locked() -> bool:
	return state in [State.VISUAL, State.BREATH, State.ATTACK]


func reset() -> void:
	attack.cancel()
	visual.clear()
	breath.clear()
	if active_state != null:
		active_state.leave()
		active_state = null
	state = State.PATROL
