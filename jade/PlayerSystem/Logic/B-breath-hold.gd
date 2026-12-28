# 脚本中文名：玩家屏息
# 脚本类型：Logic
# 脚本作用：独立记录屏息状态并通知监听者。
# 创建者：Maluxiye

class_name BBreathHold
extends Node

## 开始或结束屏息时报告当前状态。
signal holding_changed(holding: bool)

## 当前是否正在屏息。
var holding := false


func update(held: bool) -> void:
	if holding != held:
		holding = held
		holding_changed.emit(held)
