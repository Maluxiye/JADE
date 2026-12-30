# 脚本中文名：影子怪物巡逻状态
# 脚本类型：Logic
# 脚本作用：沿刷新朝向往返选择巡逻路点。
# 创建者：Maluxiye

class_name BShadowPatrol
extends BShadowState

## 当前巡逻路点相对刷新点的方向，追击结束后继续原来的路线。
@onready var _direction := -global_basis.z.normalized()


func move(movement: BShadowMovement, dt: float) -> void:
	# 只有巡逻选点受半径约束，换向时目标移到刷新点另一侧。
	var goal := movement.spawn + _direction * movement.patrol_radius
	if movement.reached(goal):
		_direction = -_direction
		goal = movement.spawn + _direction * movement.patrol_radius
	movement.go_to(goal, movement.patrol_speed, dt)
