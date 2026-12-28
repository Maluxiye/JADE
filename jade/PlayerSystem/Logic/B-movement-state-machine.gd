# 脚本中文名：移动状态机
# 脚本类型：Logic
# 脚本作用：按方向和奔跑资格决定待机、行走或奔跑。
# 创建者：Maluxiye

class_name BMovementStateMachine
extends Node

## 互斥的主动移动模式。
enum Mode { IDLE, WALK, RUN }
## 当前帧采用的移动模式。
var mode := Mode.IDLE


func decide(intent: BPlayerIntent, can_run: bool) -> Mode:
	if intent.direction.is_zero_approx():
		mode = Mode.IDLE
	elif intent.run_held and can_run:
		mode = Mode.RUN
	else:
		mode = Mode.WALK
	return mode
