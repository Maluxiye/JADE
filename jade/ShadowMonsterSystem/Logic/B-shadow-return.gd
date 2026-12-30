# 脚本中文名：影子怪物返回状态
# 脚本类型：Logic
# 脚本作用：保持返回速度向刷新点移动。
# 创建者：Maluxiye

class_name BShadowReturn
extends BShadowState


func move(movement: BShadowMovement, dt: float) -> void:
	movement.go_to(movement.spawn, movement.return_speed, dt)
