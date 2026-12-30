# 脚本中文名：影子怪物状态机
# 脚本类型：Logic
# 脚本作用：按实时可见性、双通道记忆和攻击进度选择行动与追踪点。
# 创建者：Maluxiye

class_name BShadowStateMachine
extends Node

## 追踪包含到达最后确认位置后的等候。
enum State { PATROL, RETURN, BREATH, VISUAL, ATTACK }

## 本帧执行的行动。
var state := State.PATROL
## 身体视觉优先级最高，最后确认后保留十秒。
var visual := BShadowClue.new(10000)
## 视觉追踪和攻击期间也持续更新的六秒气息记录。
var breath := BShadowClue.new(6000)
## 负责近身攻击起手、命中和收招。
@onready var attack: BShadowAttack = $Attack


func tick(target: BPlayer, seen: bool, home: bool, dt: float, now_ms: int) -> void:
	if state == State.ATTACK:
		if not attack.advance(dt, target, seen):
			return
	elif attack.try_start(target, seen):
		state = State.ATTACK
		return
	if visual.is_valid(now_ms):
		state = State.VISUAL
	elif breath.is_valid(now_ms):
		state = State.BREATH
	elif state != State.PATROL:
		state = State.PATROL if home else State.RETURN


func destination() -> Vector3:
	return visual.position if state == State.VISUAL else breath.position


func is_locked() -> bool:
	return state in [State.VISUAL, State.BREATH, State.ATTACK]


func reset() -> void:
	attack.cancel()
	visual.clear()
	breath.clear()
	state = State.PATROL
