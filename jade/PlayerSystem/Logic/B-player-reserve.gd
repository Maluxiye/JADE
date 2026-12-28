# 脚本中文名：玩家体力与肺活量
# 脚本类型：Logic
# 脚本作用：分别管理体力或肺活量的消耗、恢复和耗尽限制。
# 创建者：Maluxiye

class_name BPlayerReserve
extends Node

## 满值时可连续使用的秒数。
@export_range(0.1, 60.0, 0.1, "or_greater", "suffix:s") var duration := 6.0
## 从耗尽恢复到满值需要的秒数。
@export_range(0.1, 60.0, 0.1, "or_greater", "suffix:s") var recovery_time := 8.0
## 剩余比例，0 表示耗尽，1 表示满值。
var ratio := 1.0
## 耗尽后暂时禁止再次使用。
var exhausted := false
## 耗尽后是否还需要松开一次按键，防止长按反复触发。
var _awaiting_release := false
## 耗尽后重新允许使用的最低比例。
@export_range(0.01, 1.0, 0.01) var restart_ratio := 0.25


func update(delta: float, active: bool, pressed: bool) -> void:
	if active and not exhausted:
		ratio = move_toward(ratio, 0.0, delta / duration)
		if is_zero_approx(ratio):
			ratio = 0.0
			exhausted = true
			_awaiting_release = pressed
		return
	ratio = move_toward(ratio, 1.0, delta / recovery_time)
	if is_equal_approx(ratio, 1.0):
		ratio = 1.0
	if not pressed:
		_awaiting_release = false
	if not _awaiting_release and (ratio >= restart_ratio or is_equal_approx(ratio, restart_ratio)):
		exhausted = false
