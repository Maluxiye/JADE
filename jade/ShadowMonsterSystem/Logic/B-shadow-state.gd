# 脚本中文名：影子怪物状态节点
# 脚本类型：Logic
# 脚本作用：为影子怪物各状态提供默认停止移动的行为。
# 创建者：Maluxiye

class_name BShadowState
extends BState


func move(movement: BShadowMovement, _dt: float) -> void:
	# 默认保持原地，攻击期间也遵循这一规则。
	movement.stop()
