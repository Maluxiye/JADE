# 脚本中文名：白盒测试场景
# 脚本类型：Logic
# 脚本作用：切换白盒固定观察者、影子怪物与双组件验收台。
# 创建者：Maluxiye

class_name BWhitebox
extends Node

## 仅在白盒验收模式创建独立测试台。
var lab: BBoxLab
## 切入测试台时单独锁定角色移动、视角和交互。
var _lab_token: BControlToken
## 指定启动时进入新盒子测试。
@export var box_mode := false
## 开启时只由影子怪物报告锁定，关闭时沿用固定观察者。
@export var shadow_mode := false
## 影子怪物测试装配及读数。
@onready var shadow: BShadowCheck = $ShadowCheck

## 按怪物决策枚举顺序显示当前意图，观察者本身不移动。
const DECISIONS := ["待机", "调查", "追击"]
## 观察者持续采样的通道及其显示名称，声音单独按事件显示。
const CHANNELS := {&"visual": "视觉", &"light": "灯光", &"breath": "气息"}

## 测试场景的决策组件，每次换房后绑定新生成的感知节点。
@onready var observer: BMonsterAI = $ObserverAI


func _ready() -> void:
	if "--check-boxes" in OS.get_cmdline_user_args():
		box_mode = true
		# 驱动常驻白盒以跨房检查测试台的销毁与重建。
		var regression: Node = load("res://DetectionSystem/Logic/B-box-regression.gd").new()
		add_child(regression)
		regression.run_whitebox(self)
	elif "--check-shadow" in OS.get_cmdline_user_args():
		# 仅请求回归时加载测试驱动，正常试玩不改变角色状态。
		var checks: Node = load("res://ShadowMonsterSystem/Logic/B-shadow-regression.gd").new()
		add_child(checks)
		checks.run(self)


func _on_room_changed(_data: BRoomData, _number: int) -> void:
	# 等待同一换房信号的隐藏点和宝箱生成完成。
	_apply_mode.call_deferred()


func _apply_mode() -> void:
	# 三种测试共享同一房间，同一时间只允许一个来源报告锁定。
	var room: BRoom = $RoomSystem.get_current_room()
	if not is_instance_valid(room) or not is_instance_valid(observer.target):
		return
	observer.perception = room.get_node("Observer")
	observer.perception.visible = not shadow_mode and not box_mode
	if box_mode:
		shadow.stop()
		observer.target.set_monster_locked(observer.perception, false)
		if not is_instance_valid(lab) or not lab.is_inside_tree():
			lab = preload("res://DetectionSystem/box_lab.tscn").instantiate()
			lab.position.y = 100.0
			room.add_child(lab)
			_lab_token = observer.target.request_control(lab, [&"move", &"look", &"interact"])
			lab.get_node("View").make_current()
		$Readout.hide()
		return
	if is_instance_valid(lab) and lab.is_inside_tree():
		observer.target.release_control(_lab_token)
		lab.get_parent().remove_child(lab)
		lab.queue_free()
		lab = null
		observer.target.get_view_camera().make_current()
	$Readout.show()
	if shadow_mode:
		observer.target.set_monster_locked(observer.perception, false)
		shadow.start(room, observer.target)
	else:
		shadow.stop()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Y:
		box_mode = not box_mode
		_apply_mode()
	elif box_mode:
		return
	elif event.is_action_pressed("whitebox_toggle_shadow"):
		shadow_mode = not shadow_mode
		_apply_mode()
	elif shadow_mode and event.is_action_pressed("whitebox_shadow_barrel"):
		shadow.start_barrel()


func _refresh() -> void:
	if box_mode:
		return
	if not is_instance_valid(observer.perception) or not is_instance_valid(observer.target):
		return
	if shadow_mode:
		$Readout/Status.text = shadow.readout()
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
	$Readout/Status.text = "红球 · %s　线索  %s\nE 交互　B 背包　Q 屏息　Shift 奔跑　T 切换影子　Y 判定盒" % [
		DECISIONS[decision], "无" if clues.is_empty() else "、".join(clues)
	]
