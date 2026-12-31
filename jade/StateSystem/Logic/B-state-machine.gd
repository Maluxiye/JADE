# 脚本中文名：通用节点状态机
# 脚本类型：Logic
# 脚本作用：按节点引用切换直属状态，统一处理重复进入和停用。
# 创建者：Maluxiye

class_name BStateMachine
extends Node3D

## 当前启用的状态，未启动或已停用时为空。
var current_state: BState


## 由具体状态机决定目标，传入空值时退出当前状态。
func switch_to(next: BState) -> void:
	if current_state == next:
		return
	if next != null and next.get_parent() != self:
		push_error("状态必须是当前状态机的直接子节点")
		return
	if current_state != null:
		current_state.leave()
	current_state = next
	if current_state != null:
		current_state.enter()
