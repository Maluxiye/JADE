# 脚本中文名：双组件验收台
# 脚本类型：Logic
# 脚本作用：展示两名观察者的实时读数和开关效果。
# 创建者：Maluxiye

class_name BBoxLab
extends Node3D

## 用相同的资源测试两个观察者独立切换模式。
const MODES := [preload("res://DetectionSystem/Examples/patrol.tres"),
		preload("res://DetectionSystem/Examples/alert.tres"), preload("res://DetectionSystem/Examples/sleep.tres")]
## 目标上负责提供全部四种线索的判定组件。
@onready var source: BDetectionComponent = $Target/DetectionComponent
## 受按键控制的观察者。
@onready var a: BPerceptionComponent = $A/PerceptionComponent
## 始终保持巡逻配置的对照观察者。
@onready var b: BPerceptionComponent = $B/PerceptionComponent
## 两名观察者最近一次收到的发声快照。
var sounds: Dictionary[BPerceptionComponent, BSenseResult] = {}
## 以观察者为键记录发现、丢失和声音次数。
var counts: Dictionary[BPerceptionComponent, Vector3i] = {}
## 按测试键独立保存凭证，重复按键撤销本次效果。
var tokens: Dictionary[int, int] = {}


func _ready() -> void:
	for listener: BPerceptionComponent in [a, b]:
		counts[listener] = Vector3i.ZERO
		listener.detected.connect(_found.bind(listener))
		listener.lost.connect(_lost.bind(listener))
		listener.sensed_event.connect(_heard.bind(listener))
	$Hud/Help.text = "G  A 切换模式	H  移墙	J / K  两项致盲	L  灯开关	O  交换前后眼	P  目标远近\nN  发声	M  静音	I  屏息	U  A 气息增强	0  复位	" + ("Y  返回白盒" if get_parent() is BRoom else "F6  重新运行")
	if "--check-boxes" in OS.get_cmdline_user_args() and get_parent() is not BRoom:
		start_checks()


func start_checks() -> void:
	# 仅自动验收时创建驱动，试玩不改变现场。
	var check: Node = load("res://DetectionSystem/Logic/B-box-regression.gd").new()
	add_child(check)
	check.run(self)


func _found(result: BSenseResult, listener: BPerceptionComponent) -> void:
	counts[listener].x += 1
	_log_hit(listener, result)


func _lost(id: int, kind: StringName, listener: BPerceptionComponent) -> void:
	counts[listener].y += 1
	print("丢失 %s 目标 %d 通道 %s 累计 %d" % [listener.get_parent().name, id, kind, counts[listener].y])


func _heard(event: BSenseResult, listener: BPerceptionComponent) -> void:
	counts[listener].z += 1
	sounds[listener] = event
	_log_hit(listener, event)


func _log_hit(listener: BPerceptionComponent, result: BSenseResult) -> void:
	print("命中 %s 目标 %d %s %s→%s t=%.4f 坐标 %s 强度 %.4f 事件 %d 发现/丢失/听到 %s" % [
			listener.get_parent().name, result.target_id, result.channel, result.source_box_id,
			result.detector_id, result.timestamp, result.position, result.strength, result.event_id,
			counts[listener]])


func _toggle(key: int, component: BBoxComponent, issuer: Node, kind: StringName, value := 0.0) -> void:
	if tokens.has(key):
		component.release(tokens[key])
		tokens.erase(key)
	else:
		tokens[key] = component.apply(issuer, value, kind)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		handle(event.keycode)


func handle(key: int) -> void:
	match key:
		KEY_G: a.set_mode(MODES[(MODES.find(a.control.profile) + 1) % MODES.size()])
		KEY_H: $Wall.position.x = 6.0 if $Wall.position.x == 0.0 else 0.0
		KEY_J: _toggle(key, a, $EffectA, &"visual")
		KEY_K: _toggle(key, a, $EffectB, &"visual")
		KEY_L: $Target/Lamp.visible = not $Target/Lamp.visible
		KEY_I: _toggle(key, source, $EffectA, &"breath")
		KEY_U: _toggle(key, a, $EffectB, &"breath", 2.0)
		KEY_M: _toggle(key, source, $EffectA, &"sound")
		KEY_N: source.boxes[&"steps"].emit_sound()
		KEY_P: $Target.position.z = -2.0 if $Target.position.z == 0.0 else 0.0
		KEY_O:
			# 将后眼转向目标并调整到足够距离，便于演示同帧接替。
			a.set_mode(MODES[1])
			a.rotation.y = PI if a.rotation.y == 0.0 else 0.0
			a.boxes[&"rear"].range_m = 5.0
		KEY_0:
			for active in tokens.keys():
				handle(active)
			$Wall.position.x = 6.0
			$Target.position.z = 0.0
			$Target/Lamp.show()
			a.rotation.y = 0.0
			a.boxes[&"rear"].range_m = 3.0
			a.set_mode(MODES[0])
			sounds.clear()
			for listener in counts:
				counts[listener] = Vector3i.ZERO


func _process(_delta: float) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree():
		$Hud/Status.text = "线索来源已移除"
		return
	# 在运行画面同时对照两个实例的有效通道和通知次数。
	var effects := PackedStringArray()
	for key in tokens:
		effects.append(OS.get_keycode_string(key))
	$Hud/Status.text = "判定与感知	目标 #%d	生效键 %s\n%s\n%s" % [
			source.actor_id, "无" if effects.is_empty() else " ".join(effects), _line(a), _line(b)]


func _line(listener: BPerceptionComponent) -> String:
	# 读数仅用于测试显示，不在感知组件中保存历史。
	var clues := PackedStringArray()
	for kind in [&"visual", &"breath", &"light"]:
		# 每种连续线索只显示当前胜出的匹配。
		var hit := listener.current(source.actor_id, kind)
		if hit != null:
			clues.append("%s→%s %.3f" % [hit.source_box_id, hit.detector_id, hit.strength])
	# 汇总各通道的信号次数。
	var tally := counts[listener]
	# 上一次发声即使静音也保留在验收界面中。
	var last: BSenseResult = sounds.get(listener)
	return "%s  %s	发现 %d / 丢失 %d / 听到 %d	%s\n	 %s" % [
			listener.get_parent().name, listener.mode_id(), tally.x, tally.y, tally.z,
			"、".join(clues) if not clues.is_empty() else "无持续线索",
			"尚未听到声音" if last == null else "上次发声 #%d  %.3fs  %s  强度 %.3f" % [
				last.event_id, last.timestamp, last.position, last.strength]]
