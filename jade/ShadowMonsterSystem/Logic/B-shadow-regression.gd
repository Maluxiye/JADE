# 脚本中文名：影子怪物自动回归
# 脚本类型：Logic
# 脚本作用：在真实白盒房间逐帧核对索敌、绕墙、攻击、返程与跨房清理。
# 创建者：Maluxiye

class_name BShadowRegression
extends Node

## 简写状态枚举，按实际怪物决策核对每次切换。
const State := BShadowStateMachine.State
## 简写攻击阶段，用于检查前摇和收招边界。
const Phase := BShadowAttack.Phase
## 白盒提供的怪物、房间和玩家测试环境。
var fixture: BShadowCheck
## 场景里实际运行的玩家。
var player: BPlayer
## 当前检查的影子怪物。
var mob: BShadowMonster
## 核对失败后以非零退出，禁止打印通过标志。
var failed := false


func run(host: BWhitebox) -> void:
	await _frames(5)
	if not host.shadow_mode:
		_press(&"whitebox_toggle_shadow")
	await _frames(5)
	fixture = host.shadow
	player = fixture.player
	mob = fixture.monster
	_expect(mob.machine.state == State.PATROL and mob.movement.speed > 0.9, "出生巡逻")
	await _state_nodes()
	await _senses()
	await _corner(7)
	await _corner(4)
	await _rediscovery()
	await _barrel()
	await _attacks()
	await _cleanup()
	if not failed:
		print("SHADOW SYSTEM PASS")
	get_tree().quit(1 if failed else 0)


func _expect(ok: bool, description: String) -> void:
	if not ok:
		failed = true
		push_error("%s  %s" % [description, fixture.readout()])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _press(action: StringName) -> void:
	# 经视口派发映射后的测试动作。
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)
	event.pressed = false
	get_viewport().push_input(event)


func _place(at: Vector3, facing: Vector3, actor: Vector3) -> void:
	player.teleport_to(Transform3D(Basis.IDENTITY, actor))
	fixture.start(fixture.room, player)
	mob = fixture.monster
	mob.position = at
	mob.look_at(at + facing)


func _state_nodes() -> void:
	# 用真实怪物场景临时挂粒子，模拟在编辑器中给气息追踪加特效。
	mob.free()
	mob = fixture.MONSTER.instantiate()
	fixture.monster = mob
	mob.position = Vector3(-5, 0, 4)
	# 记录单次进入和退出，持续追踪时不得重复启动特效。
	var events: Array[String] = []
	# 只在此项回归中使用的气息粒子。
	var particles := CPUParticles3D.new()
	particles.emitting = true
	particles.position = Vector3(0, 1, -0.5)
	# 气息节点直接拥有粒子，位置和朝向应继承怪物。
	var track: BShadowState = mob.get_node("StateMachine/BreathTrack")
	track.add_child(particles)
	track.entered.connect(func(): events.append("进入"))
	track.exited.connect(func(): events.append("退出"))
	fixture.room.add_child(mob)
	mob.bind_target(player)
	player.position = Vector3(4, 0, 4)
	await _frames(4)
	_check_active("Patrol")
	_expect(not particles.emitting, "非当前状态粒子待机")
	player.position.x = 2.0
	await _frames(6)
	_check_active("BreathTrack")
	_expect(events == ["进入"] and particles.emitting, "持续追踪只启用一次")
	_expect(particles.global_position.is_equal_approx(mob.to_global(particles.position)), "特效跟随怪物转向和位移")
	player.position.x = -1.5
	await _frames(3)
	_check_active("VisualTrack")
	_expect(events == ["进入", "退出"] and not particles.emitting, "切换视觉后停止气息粒子")
	player.position.x = -3.4
	await _frames(6)
	_check_active("Attack")
	player.position = Vector3(6, 0, -6)
	await _frames(602)
	_check_active("Return")
	player.position = Vector3(2, 0, 4)
	await _frames(3)
	_check_active("BreathTrack")
	_expect(particles.emitting and events == ["进入", "退出", "进入"], "返回途中重入气息状态并重播粒子")
	mob.clear_target()
	_check_active("")
	_expect(not particles.emitting and events == ["进入", "退出", "进入", "退出"], "清除目标时停止特效")
	print("STATE NODES  巡逻、气息、视觉、攻击、返回、重入、清理")


func _check_active(expected: String) -> void:
	# 清理后允许全部停用，其他时刻只有当前节点可见且能处理。
	for child in mob.machine.get_children():
		if child is BShadowState:
			# 按场景节点名核对实际启用状态和状态机引用。
			var enabled := child.name == expected
			_expect(child.active == enabled and child.is_visible_in_tree() == enabled
				and child.can_process() == enabled and (mob.machine.active_state == child) == enabled,
				"%s 的启停应对应状态 %s" % [child.name, expected])


func _senses() -> void:
	player.get_view_camera().get_node("CrystalLantern").show()
	_place(Vector3(-5, 0, 4), Vector3.LEFT, Vector3(3.08, 0, 4))
	mob.movement.patrol_radius = 0
	mob.movement.spawn = mob.position
	await _frames(4)
	_expect(not mob.machine.is_locked(), "8 米外不锁定")
	player.position.x = 2.99
	await _frames(2)
	_expect(mob.machine.state == State.BREATH, "背后 7.99 米应闻到")
	Input.action_press("hold_breath")
	# 屏息期间有灯光和脚步，仍须固定在最后闻到的位置。
	var last := mob.machine.breath.position
	player.position.x = 2.1
	player.footsteps.stepped.emit(player.global_position)
	await _frames(5)
	_expect(mob.machine.breath.position == last and mob.machine.state == State.BREATH, "灯光脚步不更新目标")
	player.position.x = -1.0
	await _frames(3)
	_expect(mob.machine.state == State.VISUAL and player.breath.holding, "屏息进入视野")
	Input.action_release("hold_breath")
	print("SENSE  ", fixture.readout())


func _corner(seconds: int) -> void:
	_place(Vector3(-2, 0, -4.5), Vector3.RIGHT, Vector3(0.65, 0, -4.5))
	await _frames(5)
	_expect(mob.machine.state == State.VISUAL, "墙前看见")
	# 玩家移到白盒灰墙另一侧，仍在气息范围内。
	var visual := mob.machine.visual.position
	player.position.x = 3.4
	await _frames(seconds * 60)
	_expect(mob.machine.visual.position == visual and mob.machine.breath.position.x > 3.3, "墙后独立记录")
	_expect(mob.movement.speed < 0.01 and mob.position.distance_to(Vector3(0.65, 0, -4.5)) < 0.2, "提前到点等候")
	# 以抑制凭证精确控制最后一次气息采样帧。
	var token := player.detection.suppress_channels(self, [&"breath"])
	player.position = Vector3(6, 0, 5)
	await _frames((10 - seconds) * 60 - 1)
	_expect(mob.machine.state == State.VISUAL and player.threats.is_threatened(), "视觉到期前保持锁定")
	await _frames(1)
	if seconds == 7:
		_expect(mob.machine.state == State.BREATH, "第 10 秒切换至气息")
		print("CORNER 10s  ", fixture.readout())
		await _frames(179)
		_expect(mob.machine.state == State.BREATH and mob.position.x > 2.0, "沿墙绕行并保持到第 13 秒")
		await _frames(1)
	_expect(mob.machine.state == State.RETURN and not player.threats.is_threatened(), "第 %d 秒按时解锁" % (seconds + 6))
	print("CORNER ", seconds + 6, "s  ", fixture.readout())
	player.detection.release(token)


func _rediscovery() -> void:
	# 沿直线走出视野，再在原视觉记录到期帧重返视野。
	_place(Vector3(-4, 0, 4), Vector3.RIGHT, Vector3(-1.5, 0, 4))
	await _frames(5)
	player.position.x = 5.0
	await _frames(599)
	_expect(mob.machine.state == State.VISUAL and mob.machine.visual.confirmed_ms < 100, "到期前视觉位置未变")
	player.position.x = 1.0
	await _frames(1)
	_expect(mob.machine.state == State.VISUAL and mob.machine.visual.confirmed_ms == mob.now_ms, "到期帧先看见再决策")
	print("REDISCOVERY  ", fixture.readout())


func _barrel() -> void:
	_press(&"whitebox_shadow_barrel")
	mob = fixture.monster
	await _frames(100)
	_expect(player.hiding_spot != null and mob.machine.state == State.BREATH, "只闻到桶内气息")
	_expect(mob.global_position.distance_to(player.global_position) < 1.55 and mob.movement.speed < 0.01, "停在桶边")
	for distance in [5.0, 9.0]:
		Input.action_press("hold_breath")
		await _frames(359)
		_expect(mob.machine.state == State.BREATH, "屏息未满 6 秒")
		await _frames(1)
		_expect(mob.machine.state == State.RETURN and is_equal_approx(mob.movement.speed, 3.0), "第 6 秒以 3 米每秒返回")
		for i in 260:
			if mob.position.distance_to(player.position) >= distance:
				break
			await _frames(1)
		_expect(mob.position.distance_to(player.position) >= distance and absf(mob.movement.speed - 3.0) < 0.02, "返回途中间距及速度")
		print("RETURN  ", fixture.readout())
		Input.action_release("hold_breath")
		await _frames(2)
		if distance == 5.0:
			_expect(mob.machine.state == State.BREATH and mob.velocity.x > 3.4, "5 米恢复后折返")
			await _frames(490)
		else:
			_expect(mob.machine.state == State.RETURN, "9 米恢复仍返回")
			await _frames(30)
			_expect(mob.machine.state == State.PATROL and absf(mob.movement.speed - 1.0) < 0.02, "抵达巡逻中心后恢复巡逻")
	_expect(player.health == 100 and player.hiding_spot != null, "未隔桶伤害或逐出")


func _attacks() -> void:
	_press(&"whitebox_shadow_barrel")
	mob = fixture.monster
	await _frames(480)
	_expect(player.lung_capacity.ratio == 1.0, "肺活量恢复后再测 10 秒")
	# 无窗口运行时通过玩家输入缓存触发与 E 同一条退出路径。
	var event := InputEventAction.new()
	event.action = &"exit_hiding"
	event.pressed = true
	player.input_source.collect(event)
	await _frames(5)
	_expect(mob.machine.attack.phase == Phase.WINDUP, "出桶进入前摇")
	Input.action_press("hold_breath")
	player.interaction_manager.try_interact(player, player.get_interaction_origin())
	await _frames(50)
	_expect(player.hiding_spot != null and mob.machine.attack.phase == Phase.RECOVERY and player.health == 100, "前摇入桶扑空收招")
	await _frames(60)
	_expect(mob.machine.state == State.VISUAL, "扑空后继续使用视觉记忆")
	await _frames(489)
	_expect(mob.machine.state == State.VISUAL and not mob.machine.breath.is_valid(mob.now_ms), "视觉到期前桶内屏息")
	Input.action_release("hold_breath")
	await _frames(1)
	_expect(mob.machine.state == State.BREATH and player.threats.is_threatened(), "视觉过期直接转追桶内气息")
	_place(Vector3(0, 0, 3), Vector3.FORWARD, Vector3(0, 0, 1.8))
	await _frames(5)
	_expect(mob.machine.attack.phase == Phase.WINDUP, "范围内起手")
	player.position.z = -0.5
	await _frames(50)
	_expect(mob.machine.attack.phase == Phase.RECOVERY and player.health == 100, "出手仍可见但后退扑空")
	player.position.z = 1.8
	await _frames(80)
	_expect(mob.machine.attack.phase == Phase.WINDUP and player.health == 100, "收招结束后重新起手")
	# 保持可见与近身，仅关闭实际受击形状，确认不会仅按距离命中。
	player.hurt_box.get_node("CollisionShape3D").disabled = true
	await _frames(60)
	_expect(mob.machine.attack.phase == Phase.RECOVERY and player.health == 100, "受击盒未覆盖时扑空")
	player.hurt_box.get_node("CollisionShape3D").disabled = false
	await _frames(108)
	_expect(mob.machine.attack.phase == Phase.RECOVERY and player.health == 90, "原地只扣一次")
	print("ATTACK  ", fixture.readout())


func _cleanup() -> void:
	_place(Vector3(0, 0, 3), Vector3.FORWARD, Vector3(0, 0, 1.8))
	# 第二只与主怪分别登记锁定，移除时不能清掉另一只。
	var other := fixture.spawn(Vector3(2, 0, 3))
	await _frames(6)
	_expect(other.machine.is_locked() and mob.machine.attack.phase == Phase.WINDUP, "双怪锁定")
	other.free()
	_expect(player.threats.is_threatened(), "单怪离场保留警告")
	# 用房间实际钥匙和门交互在出手前触发换房。
	var room := fixture.room
	room.key.interact(player)
	room.exit_door.interact(player)
	_check_active("")
	_expect(not mob.machine.is_locked() and mob.machine.visual.confirmed_ms == -1 and mob.machine.attack.phase == Phase.IDLE, "离场重置")
	await _frames(70)
	mob = fixture.monster
	_expect(room != fixture.room and mob.movement.speed > 0.9 and player.health == 90 and not player.threats.is_threatened(), "换房不结算旧攻击")
	_press(&"whitebox_toggle_shadow")
	await _frames(5)
	_expect(not is_instance_valid(fixture.monster) and player.can_perform(&"move"), "恢复普通白盒")
	# 恢复普通模式时，红球仍可独立锁定，切走时不残留。
	player.position = Vector3(4.9, 0, -3)
	await _frames(12)
	_expect(player.threats.is_threatened(), "固定观察者恢复")
	_press(&"whitebox_toggle_shadow")
	await _frames(5)
	mob = fixture.monster
	_expect(not player.threats.is_threatened(), "切换模式撤销红球锁定")
	player.request_damage(120)
	_expect(player.health == 0 and player.can_perform(&"move") and player.hud.get_node("Health").visible, "归零仍可操作")
	player.position = mob.position + Vector3.FORWARD * 1.2
	await _frames(5)
	_expect(mob.machine.is_locked(), "目标移除前已锁定")
	player.get_parent().remove_child(player)
	_expect(mob.machine.breath.confirmed_ms == -1 and not mob.machine.is_locked() and not player.threats.is_threatened(), "移除玩家清空状态")
	player.queue_free()
	await _frames(70)
	_expect(mob.machine.attack.phase == Phase.IDLE, "移除目标后保持无攻击")
	print("CLEANUP  双怪、换房、移除玩家、零生命")
