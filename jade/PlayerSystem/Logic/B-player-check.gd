# 脚本中文名：玩家系统验证
# 脚本类型：Logic
# 脚本作用：验证独立玩家的体力、肺活量、移动、镜头、躲藏、权限和来源清理。
# 创建者：Maluxiye

class_name BPlayerCheck
extends Node3D

## 测试场景中的玩家，不依赖搜索和房间管理器。
@onready var player: BPlayer = $Player
## 统计实际产生的脚步次数。
var _steps := 0
## 只统计真正传出的脚步和落地事件。
var _sounds := 0


func _process(_delta: float) -> void:
	$CheckHUD/Channels.text = "视觉 %s    光源 %s    声音 %s    气息 %s    发声次数 %d\n[E] 进出隐藏点    [Q] 按住屏息" % [
		_state(&"visual"), _state(&"light"), _state(&"sound"), _state(&"breath"), _sounds
	]


func _state(channel: StringName) -> String:
	return "开" if player.detection.is_detection_enabled(channel) else "关"


func _ready() -> void:
	player.detection.sound.sound_emitted.connect(func(_event: BSoundEvent): _sounds += 1)
	if not "--check-player" in OS.get_cmdline_user_args():
		return
	# 仅在测试中开启灯笼，验证隐藏点对可用光源的抑制。
	player.get_view_camera().get_node("CrystalLantern").show()
	player.footsteps.stepped.connect(func(_at: Vector3): _steps += 1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(InputMap.action_get_events("run")[0].physical_keycode == KEY_SHIFT)
	assert(player.detection.is_detection_enabled(&"visual"))
	assert(player.detection.is_detection_enabled(&"light"))
	_check_reserves()
	# 两个来源共享警告，离场还应释放同一来源的所有操作申请。
	var source := Node.new()
	add_child(source)
	player.set_monster_locked(source, true)
	player.set_monster_locked(self, true)
	player.set_monster_locked(self, false)
	assert(player.threats.is_threatened())
	player.request_control(source, [&"look"], true)
	player.request_control(source, [&"move"])
	source.free()
	assert(not player.threats.is_threatened() and not player.controls_locked)
	assert(not player.control.cursor_requested)
	# 使用现有交互管理器选中出生点前方的隐藏点。
	var spot: BHidingSpot = $HidingSpot
	player.interaction_manager.try_interact(player, player.get_interaction_origin())
	assert(is_equal_approx(player.get_interaction_origin().global_position.y - player.global_position.y, 1.65))
	assert(player.hiding_spot == spot and not player.can_perform(&"move"))
	assert(player.can_perform(&"look") and not player.can_perform(&"interact"))
	for channel in [&"visual", &"light", &"sound"]:
		assert(not player.detection.is_detection_enabled(channel))
	assert(player.detection.is_detection_enabled(&"breath"))
	Input.action_press("hold_breath")
	await get_tree().physics_frame
	assert(player.breath.holding and not player.detection.is_detection_enabled(&"breath"))
	# 用独立退出动作离开，屏息仍保留。
	var event := InputEventAction.new()
	event.action = &"exit_hiding"
	event.pressed = true
	player.input_source.collect(event)
	await get_tree().physics_frame
	assert(player.hiding_spot == null and player.breath.holding)
	for channel in [&"visual", &"light", &"sound"]:
		assert(player.detection.is_detection_enabled(channel))
	assert(not player.detection.is_detection_enabled(&"breath"))
	Input.action_release("hold_breath")
	assert(spot.try_enter(player))
	spot.free()
	assert(player.hiding_spot == null and not player.controls_locked)
	assert(player.detection.is_detection_enabled(&"sound"))
	player.hud.free()
	player.interaction_manager.free()
	# 无界面与管理器时仍能转向和行走。
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(0, 40)
	player.input_source.collect(motion)
	await get_tree().physics_frame
	assert(not player.breath.holding and player.camera_rig.pivot.rotation.x < 0.0)
	assert(player.detection.is_detection_enabled(&"breath"))
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.action_press("move_forward")
		Input.action_press("run")
		await get_tree().physics_frame
		assert(player.state_machine.mode == BMovementStateMachine.Mode.RUN)
		Input.action_release("run")
		await get_tree().physics_frame
		assert(player.state_machine.mode == BMovementStateMachine.Mode.WALK)
		Input.action_release("move_forward")
		assert(player.position.z < -0.05)
		player.teleport_to(Transform3D.IDENTITY)
		await get_tree().physics_frame
		print("RUN INPUT PASS")
	# 在有无窗口两种环境下均验证奔跑资格与实际碰撞。
	var intent := BPlayerIntent.new()
	intent.direction = Vector2.UP
	intent.run_held = true
	assert(player.state_machine.decide(intent, false) == BMovementStateMachine.Mode.WALK)
	assert(player.state_machine.decide(intent, true) == BMovementStateMachine.Mode.RUN)
	player.set_physics_process(false)
	# 从静止走过四分之一周期，分别验证走动和冲刺的最大偏移。
	var stride_result := BMotionResult.new()
	for running in [false, true]:
		stride_result.ground_distance = 0.0
		player.camera_rig.update_effects(stride_result, running, 1.0 / 60.0)
		assert(is_zero_approx(player.camera_rig.effects.position.y))
		stride_result.ground_distance = 0.4
		player.camera_rig.update_effects(stride_result, running, 1.0 / 60.0)
		var height := player.camera_rig.run_bob_height if running else player.camera_rig.walk_bob_height
		assert(is_equal_approx(player.camera_rig.effects.position.y, height))
	for i in 90:
		# 连续向墙奔跑，抵墙后实际步距应归零。
		var result := player.movement.step(1.0 / 60.0, intent, BMovementStateMachine.Mode.RUN)
		player.footsteps.update(result)
		player.camera_rig.update_effects(result, true, 1.0 / 60.0)
		if i > 70:
			assert(result.ground_distance < 0.0001)
		await get_tree().physics_frame
	assert(_steps == 2 and _sounds == 2 and is_zero_approx(player.camera_rig.effects.position.y))
	player.movement.external_velocity = Vector3.RIGHT
	player.teleport_to(Transform3D.IDENTITY)
	assert(player.velocity == Vector3.ZERO and player.movement.external_velocity == Vector3.ZERO)
	assert(player.camera_rig.pivot.rotation.x == 0.0 and _steps == 2)
	print("PLAYER SYSTEM PASS")
	get_tree().quit()


func _check_reserves() -> void:
	# 无窗口时直接提供方向，按键仍经过输入映射。
	var intent := BPlayerIntent.new()
	Input.action_press("run")
	Input.action_press("hold_breath")
	intent.run_held = true
	player.update_abilities(intent, 1.0)
	assert(player.stamina.ratio == 1.0)
	intent.direction = Vector2.UP
	intent.breath_held = true
	assert(player.update_abilities(intent, 3.0) == BMovementStateMachine.Mode.RUN)
	assert(is_equal_approx(player.stamina.ratio, 0.5))
	assert(player.hud.get_node("Reserves/Stamina").visible)
	player.teleport_to(player.global_transform)
	assert(is_equal_approx(player.lung_capacity.ratio, 0.7))
	assert(player.update_abilities(intent, 3.0) == BMovementStateMachine.Mode.WALK)
	assert(not player.can_perform(&"run") and player.breath.holding)
	player.update_abilities(intent, 4.0)
	assert(not player.breath.holding and player.detection.is_detection_enabled(&"breath"))
	assert(not player.can_perform(&"run") and not player.can_perform(&"hold_breath"))
	Input.action_release("run")
	Input.action_release("hold_breath")
	intent.run_held = false
	intent.breath_held = false
	player.update_abilities(intent, 1.0)
	assert(player.can_perform(&"run") and not player.can_perform(&"hold_breath"))
	player.update_abilities(intent, 1.0)
	assert(player.can_perform(&"hold_breath"))
	player.update_abilities(intent, 6.0)
	assert(not player.hud.get_node("Reserves/Stamina").visible)
	assert(not player.hud.get_node("Reserves/LungCapacity").visible)
	print("PLAYER RESERVES PASS")
