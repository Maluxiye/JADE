# 脚本中文名：双组件自动验收
# 脚本类型：Logic
# 脚本作用：驱动实际物理帧和白盒换房验证感知与判定行为。
# 创建者：Maluxiye

class_name BBoxRegression
extends Node

## 核对失败总数，决定退出码。
var _failures := 0
## 仅记录观察者 A 的视觉发现和丢失次数。
var _changes := Vector2i.ZERO
## 实际发生的模式变更次数。
var _modes := 0
## 运行中的实例，用于检验回调内查询。
var _lab: BBoxLab


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		push_error("BOX FAIL " + label)


func _wait(frames := 4) -> void:
	for i in frames:
		await get_tree().physics_frame


func _key(code: Key) -> void:
	# 通过引擎的按键分发进入白盒切换逻辑。
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	Input.parse_input_event(key)
	await _wait()


func run_whitebox(world: BWhitebox) -> void:
	await _wait(10)
	_check(is_instance_valid(world.lab), "白盒进入验收台")
	await _exercise(world.lab)
	# 使用已有钥匙与房门交互切换实际房间。
	var rooms: BRoomManager = world.get_node("RoomSystem")
	# 记录旧房间实例以排查跨房投递。
	var room := rooms.get_current_room()
	# 换房后旧观察者必须离场。
	var old: WeakRef = weakref(world.lab.a)
	# 白盒真实玩家用于房间交互。
	var player: BPlayer = world.get_node("Player")
	room.key.interact(player)
	room.exit_door.interact(player)
	await _wait(10)
	_check(old.get_ref() == null and room != rooms.get_current_room(), "旧观察者卸载")
	_check(world.lab.counts[world.lab.a].z == 0, "换房没有历史声音")
	world.lab.handle(KEY_N)
	_check(world.lab.counts[world.lab.a].z == 1, "新房没有重复订阅")
	await _key(KEY_Y)
	_check(not world.box_mode and player.get_view_camera().current, "切回原白盒")
	# 退出测试台后仅保留白盒固定观察者，旧房间与测试台均不得继续监听。
	var listeners := get_tree().get_nodes_in_group(BPerceptionComponent.LISTENERS)
	_check(listeners == [world.observer.perception], "移除后仅保留当前白盒观察者")
	# 用换房后的实际玩家验证红球读数，防止只验证到独立测试台。
	player.teleport_to(Transform3D(Basis.IDENTITY, Vector3(4.9, 0, -3.5)))
	await _wait()
	# 头和躯干都可见时，组件只报告一个目标。
	var eye := world.observer.perception
	_check(eye.targets(&"visual") == [player.get_instance_id()], "白盒红球发现真实玩家")
	_check(world.observer.decide() == BMonsterAI.Decision.CHASE, "红球视觉追击")
	# 单独遮住头部，躯干继续被看见。
	var head := player.detection.apply(self, 0.0, &"visual", &"head")
	await _wait()
	# 读取实际获胜部位，不依赖判定盒遍历顺序。
	var remaining := eye.current(player.get_instance_id(), &"visual")
	_check(remaining != null and remaining.source_box_id == &"torso", "躯干接替头部")
	player.detection.release(head)
	player.footsteps.landed.emit(player.global_position)
	_check(world.observer.heard_recently(), "红球收到玩家落地事件")
	# 只保留记忆时不能继续追击。
	var hidden := player.detection.apply(self, 0.0)
	await _wait()
	_check(world.observer.decide() == BMonsterAI.Decision.INVESTIGATE, "调查使用最近快照")
	player.detection.release(hidden)
	await _key(KEY_Y)
	_check(world.box_mode and world.lab.a.targets(&"visual").size() == 1, "再次进入")
	_finish()


func run(lab: BBoxLab) -> void:
	await _wait()
	await _exercise(lab)
	_finish()


func _finish() -> void:
	if _failures == 0:
		print("BOX SYSTEM PASS")
	get_tree().quit(0 if _failures == 0 else 1)


func _found(hit: BSenseResult) -> void:
	if hit.channel == &"visual":
		_changes.x += 1
		_check(_lab.a.current(hit.target_id, hit.channel) != null, "发现前已提交")


func _lost(id: int, kind: StringName) -> void:
	if kind == &"visual":
		_changes.y += 1
		_check(_lab.a.current(id, kind) == null, "丢失前已提交")


func _mode(_old: StringName, _new: StringName) -> void:
	_modes += 1


func _exercise(lab: BBoxLab) -> void:
	_lab = lab
	# 测试控制端和对照端。
	var a := lab.a
	# 同模式独立实例。
	var b := lab.b
	# 提供四种通道的目标。
	var s := lab.source
	# 全程使用同一个目标实例编号。
	var id := s.actor_id
	a.detected.connect(_found)
	a.lost.connect(_lost)
	a.mode_changed.connect(_mode)
	_check(a.targets(&"visual") == [id] and b.targets(&"visual") == [id], "初始视觉")
	s.set_type(&"visual", false)
	await _wait()
	_check(a.current(id, &"visual") == null and a.current(id, &"light") != null, "严格匹配类型")
	_changes = Vector2i.ZERO
	s.set_type(&"visual", true)
	await _wait()
	lab.handle(KEY_O)
	await _wait()
	_check(a.current(id, &"visual").detector_id == &"rear", "后眼接替")
	_check(a.current(id, &"visual").source_box_id == &"head", "平局按固定 ID 排序")
	s.set_box(&"head", false)
	await _wait()
	_check(a.current(id, &"visual").source_box_id == &"torso", "躯干接替")
	s.set_box(&"torso", false)
	await _wait()
	_check(_changes == Vector2i(1, 1), "多盒合并仅一次发现和丢失 " + str(_changes))
	s.set_type(&"visual", true)
	lab.handle(KEY_0)
	await _wait()
	lab.handle(KEY_H)
	await _wait()
	_check(a.current(id, &"visual") == null and a.current(id, &"light") == null, "真实墙体遮挡")
	_check(a.current(id, &"breath") != null, "遮挡不影响气息")
	lab.handle(KEY_H)
	await _wait()
	lab.handle(KEY_P)
	await _wait()
	_check(a.current(id, &"visual") == null and b.current(id, &"visual") != null, "两只眼睛距离独立")
	lab.handle(KEY_P)
	await _wait()
	lab.handle(KEY_J)
	lab.handle(KEY_K)
	_modes = 0
	lab.handle(KEY_G)
	a.set_mode(lab.MODES[1])
	lab.handle(KEY_J)
	await _wait()
	_check(_modes == 1 and b.mode_id() == &"patrol", "模式只改变 A 一次")
	_check(a.current(id, &"visual") == null and b.current(id, &"visual") != null, "只解除一个来源")
	lab.handle(KEY_K)
	await _wait()
	_check(a.current(id, &"visual") != null, "静止解除致盲")
	# 增加同类盒子，验证既有效果与运行时形状独立。
	var token := a.apply(lab.get_node("EffectA"), 0.0, &"visual")
	# 复制已登记的前眼并使用新标识。
	var extra: BVisualDetector = a.boxes[&"front"].duplicate()
	extra.box_id = &"extra"
	a.add_child(extra)
	a.set_box(&"extra", true)
	extra.shape_node.shape.radius = 1.0
	_check(not extra.is_active() and a.boxes[&"front"].shape_node.shape.radius == 5.0, "新眼抑制与形状隔离")
	extra.free()
	a.release(token)
	a.release(token)
	await _strength_and_sound(lab)
	await _isolation(lab)
	# 发光点关闭时解除遮光应继续保持无光。
	var dark := s.apply(lab, 0.0, &"light")
	lab.handle(KEY_L)
	s.release(dark)
	await _wait()
	_check(a.current(id, &"light") == null, "解除后不擅自点灯")
	lab.handle(KEY_L)
	await _wait()
	_check(a.current(id, &"light") != null, "重开灯光")
	# 独立卸载组件并重新挂回原对象。
	var target := s.get_parent()
	target.remove_child(s)
	await _wait()
	_check(a.targets(&"visual").is_empty() and b.targets(&"breath").is_empty(), "组件卸载")
	target.add_child(s)
	await _wait()
	_check(a.current(id, &"visual") != null, "重新挂载")
	target.queue_free()
	await _wait()
	_check(a.targets(&"visual").is_empty() and b.targets(&"light").is_empty(), "目标移除")


func _strength_and_sound(lab: BBoxLab) -> void:
	# 调整到精确五米，核对未舍入的传播值。
	var a := lab.a
	# 判定组件跟随目标移动。
	var s := lab.source
	# 保留观察者原始站位。
	var start: Vector3 = lab.get_node("A").position
	lab.get_node("A").position = Vector3(0, 0, 5)
	await _wait()
	_check(is_equal_approx(a.current(s.actor_id, &"breath").strength, 1.0 / 6.0), "五米气息")
	# 使用可单独移除的药水来源。
	var potion := Node.new()
	lab.add_child(potion)
	s.apply(potion, 0.5, &"breath")
	s.apply(potion, 1.0, &"breath")
	await _wait()
	_check(a.current(s.actor_id, &"breath") == null, "药水使气息低于阈值")
	lab.handle(KEY_U)
	await _wait()
	_check(a.current(s.actor_id, &"breath") != null, "强化灵敏度")
	lab.handle(KEY_I)
	potion.free()
	await _wait()
	_check(a.current(s.actor_id, &"breath") == null, "移除来源保留屏息")
	lab.handle(KEY_I)
	lab.handle(KEY_U)
	await _wait()
	_check(is_equal_approx(a.current(s.actor_id, &"breath").strength, 1.0 / 6.0), "同源效果自动释放")
	lab.handle(KEY_N)
	# 保存首次发声时刻和位置，随后移动听者。
	var first := lab.sounds[a]
	lab.handle(KEY_M)
	lab.handle(KEY_N)
	lab.handle(KEY_M)
	lab.get_node("A").position.z = 50
	lab.handle(KEY_N)
	_check(lab.counts[a].z == 1 and first.position == s.boxes[&"steps"].global_position, "双耳去重、静音与移动")
	lab.get_node("A").position = start
	lab.handle(KEY_N)
	lab.handle(KEY_N)
	_check(lab.counts[a].z == 3 and lab.sounds[a].event_id != first.event_id, "连续三次发声")
	_check(a.targets(&"sound").is_empty() and lab.sounds[a].timestamp >= first.timestamp, "声音不进入持续表")
	await _wait()


func _isolation(lab: BBoxLab) -> void:
	# 另一名观察者作为对照组，交换感知范围时不改变目标。
	var a := lab.a
	# 当前线索来源。
	var s := lab.source
	# 固定旧值，确保回调外部的修改不会写回组件。
	var copy := a.current(s.actor_id, &"visual")
	copy.strength = -1.0
	_check(a.current(s.actor_id, &"visual").strength > 0.0, "查询快照隔离")
	# 躯干增强时切换主采样点，恢复同强度后保持原匹配。
	var boost := s.apply(lab, 2.0, &"visual", &"torso")
	await _wait()
	_check(a.current(s.actor_id, &"visual").source_box_id == &"torso", "单盒增强")
	s.release(boost)
	await _wait()
	_check(a.current(s.actor_id, &"visual").source_box_id == &"torso", "平局保持上次命中")
	# 检查朝向和强度独立，增益不能绕过视角。
	a.set_mode(lab.MODES[0])
	a.rotation.y = PI
	boost = a.apply(lab, 4.0, &"visual")
	await _wait()
	_check(a.current(s.actor_id, &"visual") == null, "增益无法突破视角")
	a.rotation.y = 0.0
	a.release(boost)
	await _wait()
	a.set_mode(lab.MODES[2])
	_check(a.targets(&"visual").is_empty() and a.targets(&"breath").is_empty(), "休眠立即清理")
	# 休眠可听，显式暂停不可听，换模式不解除暂停。
	var before := lab.counts[a].z
	lab.handle(KEY_N)
	a.set_stopped(true)
	a.set_mode(lab.MODES[0])
	lab.handle(KEY_N)
	_check(lab.counts[a].z == before + 1 and a.targets(&"visual").is_empty(), "显式停用优先")
	a.set_stopped(false)
	# 将听者临时放入独立作用域，验证连续线索和瞬时事件均被隔离。
	a.scope = lab.get_node("EffectA")
	lab.handle(KEY_N)
	await _wait()
	_check(lab.counts[a].z == before + 1 and a.targets(&"visual").is_empty(), "跨区域隔离")
	a.scope = lab
	# 共用同一父节点的观察者不能检测自身。
	var actor := a.get_parent()
	actor.remove_child(a)
	s.get_parent().add_child(a)
	lab.handle(KEY_N)
	await _wait()
	_check(lab.counts[a].z == before + 1 and a.targets(&"breath").is_empty(), "排除自身")
	s.get_parent().remove_child(a)
	actor.add_child(a)
	await _wait()
	_check(a.targets(&"visual").size() == 1, "感知组件装回后恢复")
