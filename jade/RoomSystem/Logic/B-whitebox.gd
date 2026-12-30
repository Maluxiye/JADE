# 脚本中文名：白盒测试场景
# 脚本类型：Logic
# 脚本作用：在白盒房间中连接固定观察者，显示其决策和实际感知到的玩家线索。
# 创建者：Maluxiye

class_name BWhitebox
extends Node

## 按怪物决策枚举顺序显示当前意图，观察者本身不移动。
const DECISIONS := ["待机", "调查", "追击"]
## 观察者持续采样的通道及其显示名称，声音单独按事件显示。
const CHANNELS := {&"visual": "视觉", &"light": "灯光", &"breath": "气息"}

## 测试场景的决策组件，每次换房后绑定新生成的感知节点。
@onready var observer: BMonsterAI = $ObserverAI


func _on_room_changed(_data: BRoomData, _number: int) -> void:
	observer.perception = $RoomSystem.get_current_room().get_node("Observer")


func _refresh() -> void:
	if not is_instance_valid(observer.perception):
		return
	# 只在观察者实际看见身体时触发玩家的锁定提示。
	var decision := observer.decide()
	observer.target.set_monster_locked(observer.perception, decision == BMonsterAI.Decision.CHASE)
	# 显示实时线索，最近半秒听到的声音短暂保留，便于辨认单次脚步。
	var clues := PackedStringArray()
	for channel in CHANNELS:
		if observer.perception.current(observer.target, channel) != null:
			clues.append(CHANNELS[channel])
	for record in observer.perception.recent():
		if record is BSoundEvent and not record.expired(Time.get_ticks_msec(), 500):
			clues.append("声音")
			break
	$Readout/Status.text = "红球 · %s　线索  %s\nE 交互　B 背包　Q 屏息　Shift 奔跑" % [
		DECISIONS[decision], "无" if clues.is_empty() else "、".join(clues)
	]
