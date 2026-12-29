# 脚本中文名：隐藏系统验证
# 脚本类型：Logic
# 脚本作用：提供双蓝方块试玩房间，验证正式关卡布局、感知、操作和异常清理。
# 创建者：Maluxiye

class_name BHidingCheck
extends Node

## 正式探索入口中的玩家。
@onready var player: BPlayer = $World/Player
## 正式探索入口中的房间管理器。
@onready var rooms: BRoomManager = $World/RoomSystem
## 房间隐藏点的生成和装卸入口。
@onready var generator: BHidingGenerator = $World/HidingSystem
## 只接收身体视觉的观察者。
@onready var observer: BMonsterAI = $ObserverAI
## 验证独立背包入口及点击操作的面板。
@onready var bag: BBackpackPanel = $World/BackpackPanel
## 测试用药水使用请求累计次数。
var _requests := 0


func _ready() -> void:
	# 自动验证先走正式首房，手动试玩直接进入固定布局。
	var automated := "--check-hiding" in OS.get_cmdline_user_args()
	# 测试场景单独配置房间目录，不改动正式资源。
	var fixture := BRoomData.new()
	fixture.room_id = &"hiding_check"
	fixture.scene = preload("res://HidingSystem/check_room.tscn")
	if automated:
		rooms.room_types[0] = rooms.room_types[0].duplicate()
		rooms.room_types[0].rooms.append(fixture)
	else:
		rooms.first_room = fixture
	player.get_view_camera().get_node("CrystalLantern").show()
	player.backpack.try_receive(&"10001", 2)
	player.backpack.try_receive(&"001", 1)
	player.item_use_requested.connect(_on_requested)
	await rooms.room_changed
	if automated:
		await get_tree().physics_frame
		if not await _check_layouts(fixture):
			get_tree().quit(1)
			return
	observer.perception = rooms.get_current_room().get_node("Observer")
	for i in 4:
		await get_tree().physics_frame
	if automated:
		if not await _check_view() or not await _check_hiding():
			get_tree().quit(1)
			return
		print("HIDING SYSTEM PASS")
		get_tree().quit()


func _on_requested(id: StringName) -> void:
	if id == &"10001":
		_requests += 1


func _unhandled_key_input(event: InputEvent) -> void:
	# F 仅在此验证场景模拟一次已成功的怪物干预。
	if event.pressed and not event.echo and event.physical_keycode == KEY_F:
		observer.intervene(player.hiding_spot, true, true)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(observer.perception):
		return
	# 只在实时视觉通过时模拟怪物锁定，失去视觉后保留调查记录。
	var state := observer.decide()
	player.set_monster_locked(observer, state == BMonsterAI.Decision.CHASE)
	# 显示观察者决策，与角色本身的四个线索开关区别开。
	var decision: String = ["已放弃", "调查最后位置", "实时看见玩家"][state]
	# 当前隐藏类型按配置编号显示，未入内时显示操作说明。
	var location := "未躲藏"
	if player.hiding_spot != null:
		location = "木酒桶内" if player.hiding_spot.type_id == &"barrel" else "稻草堆内"
	$Readout/State.text = "%s　　视觉 %s　气息 %s　光源 %s　声音 %s\n红色观察者　%s　　最后坐标 (%.1f, %.1f)\n左侧木酒桶　右侧稻草堆　　药水请求 %d 次\nE 进出　按住 Q 屏息　B 背包　F 模拟强制退出" % [
		location, _state(&"visual"), _state(&"breath"), _state(&"light"), _state(&"sound"),
		decision, observer.last_position.x, observer.last_position.z, _requests
	]


func _state(channel: StringName) -> String:
	return "开" if player.detection.is_detection_enabled(channel) else "关"


func _switch_to(data: BRoomData) -> void:
	rooms.room_types[0].rooms = [data]
	# 通过原有房间钥匙和出口触发切换。
	var room := rooms.get_current_room()
	room.key.interact(player)
	room.exit_door.interact(player)
	assert(rooms.get_current_data() == data and room != rooms.get_current_room())


func _snapshot() -> Dictionary:
	# 按实际生成位置记录类型，验证不重复且全部在候选点上。
	var result := {}
	# 当前地形手摆的候选配置。
	var config: BHidingRoomConfig = rooms.get_current_room().get_node("HidingPoints")
	# 本次只校验一次候选池。
	var candidates := config.valid_points()
	for spot: BHidingSpot in rooms.get_current_room().find_children("*", "BHidingSpot", true, false):
		assert(not result.has(spot.transform))
		assert(candidates.any(func(p: BHidingCandidate): return config.transform * p.transform == spot.transform))
		assert(spot.can_interact(player) and spot.type_id in [&"barrel", &"haystack"])
		result[spot.transform] = spot.type_id
	assert(result.size() >= config.min_count and result.size() <= config.max_count)
	return result


func _check_layouts(fixture: BRoomData) -> bool:
	# 无有效点时应明确指出配置出错的房间。
	var empty := BHidingRoomConfig.new()
	empty.room_id = &"empty_room"
	assert(empty.validate().contains("empty_room"))
	empty.free()
	# 按正式首房、随机池顺序加载各地形，再回到原房间复核。
	var catalog: Array[BRoomData] = [rooms.first_room]
	catalog.append_array(rooms.room_types[0].rooms)
	assert(generator._layouts.size() == catalog.size())
	for data in catalog:
		if data == fixture:
			continue
		if rooms.get_current_data() != data:
			_switch_to(data)
		# 同一编号重载前的初始位置与类型。
		var before := _snapshot()
		assert(not before.is_empty())
		_switch_to(data)
		assert(_snapshot() == before)
		print("LAYOUT PASS  ", data.room_id, "  ", before.size())
		await get_tree().physics_frame
	_switch_to(fixture)
	return true


func _press_key(key: Key) -> void:
	# 经视口投递真实键位，覆盖输入映射和面板消费。
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	get_viewport().push_input(event)
	event.pressed = false
	get_viewport().push_input(event)


func _check_bag() -> bool:
	_press_key(KEY_B)
	assert(bag.visible and player.control.cursor_requested)
	# 两类物品按名称排序，材料不可用。
	var rows := bag.get_node("%Rows")
	assert(rows.get_child_count() == 2 and rows.get_child(1).disabled)
	assert(not player.request_item_use(&"001"))
	player.control.hiding_rules.allowed_items.clear()
	assert(not player.request_item_use(&"10001") and _requests == 0)
	player.control.hiding_rules.allowed_items.append(&"10001")
	rows.get_child(0).pressed.emit()
	assert(_requests == 1 and player.backpack.inventory.get_items()[&"10001"] == 2)
	bag.get_node("%Sort").pressed.emit()
	assert(rows.get_child(0).disabled and not rows.get_child(1).disabled)
	_press_key(KEY_B)
	assert(not bag.visible and not player.control.cursor_requested)
	assert(player.hiding_spot != null and not player.can_perform(&"move"))
	return true


func _check_view() -> bool:
	# 从正面和侧面进入同一木桶，视点应重合，退出后各自恢复。
	var barrel: BHidingSpot = rooms.get_current_room().get_node("HidingSpot_Barrel")
	# 记录原始出生点以便继续验证其他玩法。
	var spawn := player.global_transform
	# 视场角在过渡前后均不应发生变化。
	var camera := player.get_view_camera()
	# 玩家自定义视场角。
	var fov := camera.fov
	assert(get_viewport().get_camera_3d() == camera)
	for offset in [Vector3.BACK, Vector3.LEFT]:
		player.position = barrel.anchor.global_position + offset * 1.6
		player.look_at(barrel.anchor.global_position)
		player.camera_rig.pivot.rotation.x = 0.23
		# 每个方向单独保存原始画面。
		var outside := camera.global_transform
		assert(barrel.try_enter(player))
		assert(camera.global_transform.is_equal_approx(outside))
		for i in 14:
			await get_tree().physics_frame
		assert(player.camera_rig.mask.modulate.a > 0.0 and player.camera_rig.mask.modulate.a < 1.0)
		barrel.force_exit()
		assert(not player.camera_rig.mask.visible and not player.camera_rig.transitioning())
		assert(camera.global_transform.is_equal_approx(outside))
		assert(barrel.try_enter(player))
		for i in 35:
			await get_tree().physics_frame
		assert(camera.global_basis.is_equal_approx(barrel.anchor.global_basis))
		assert(camera.global_position.is_equal_approx(barrel.anchor.global_position + Vector3.UP * 1.65))
		assert(camera.fov == fov)
		# 两个方向各连续转动两圈以上，每次检查实际朝向和俯仰上限。
		var expected_yaw := player.rotation.y
		for direction in [-1, 1]:
			for step in 9:
				# 每帧水平转动四分之一圈，交替抬头和低头。
				var delta_yaw: float = direction * PI / 2.0
				# 垂直输入超过俯仰限制，验证水平方向仍能自由转动。
				var pitch_sign := 1.0 if step % 2 == 0 else -1.0
				# 使用玩家当前的鼠标灵敏度换算位移。
				var motion := InputEventMouseMotion.new()
				motion.screen_relative = -Vector2(delta_yaw, pitch_sign * PI) / player.input_source.mouse_sensitivity
				player.input_source.collect(motion)
				await get_tree().physics_frame
				expected_yaw += delta_yaw
				assert(absf(angle_difference(expected_yaw, camera.global_rotation.y)) < 0.0001)
				assert(is_equal_approx(camera.global_rotation_degrees.x, pitch_sign * 30.0))
		# 整理背包不改变已达到的观察角度。
		var observed := camera.global_transform
		_press_key(KEY_B)
		await get_tree().physics_frame
		_press_key(KEY_B)
		await get_tree().physics_frame
		assert(camera.global_transform.is_equal_approx(observed))
		player.exit_hiding()
		assert(camera.global_transform.is_equal_approx(observed))
		for i in 35:
			await get_tree().physics_frame
		assert(camera.global_transform.is_equal_approx(outside))
		assert(not player.camera_rig.mask.visible and camera.fov == fov)
	player.teleport_to(spawn)
	for i in 4:
		await get_tree().physics_frame
	print("VIEW PASS  正侧进入、水平双向多圈、俯仰限位、背包、同步淡入淡出和中断")
	return true


func _check_hiding() -> bool:
	# 出生点正前方的木酒桶，测试使用正式交互管理器。
	var room := rooms.get_current_room()
	# 固定房间内只抑制视觉的实例。
	var barrel: BHidingSpot = room.get_node("HidingSpot_Barrel")
	# 固定房间内同时抑制视觉与光源的实例。
	var hay: BHidingSpot = room.get_node("HidingSpot_Haystack")
	# 记录最后被观察者看到的位置，进入后不应随玩家移动。
	var last := observer.last_position
	# 离开后应回到进入前的安全站位。
	var outside := player.global_position
	assert(player.threats.is_threatened() and observer.decide() == BMonsterAI.Decision.CHASE)
	player.interaction_manager.try_interact(player, player.get_interaction_origin())
	assert(player.hiding_spot == barrel and not hay.try_enter(player))
	assert(player.global_position.is_equal_approx(barrel.anchor.global_position))
	for action in [&"move", &"run", &"interact"]:
		assert(not player.can_perform(action))
	assert(player.interaction_manager.get_interaction_target(player, player.get_interaction_origin()) == null)
	assert(not player.detection.is_detection_enabled(&"visual"))
	for channel in [&"breath", &"light", &"sound"]:
		assert(player.detection.is_detection_enabled(channel))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(player.camera_rig.transitioning())
	for i in 34:
		await get_tree().physics_frame
	assert(not player.camera_rig.transitioning())
	assert(player.camera_rig.mask.visible and is_equal_approx(player.camera_rig.mask.modulate.a, 1.0))
	assert(observer.decide() == BMonsterAI.Decision.INVESTIGATE and observer.last_position == last)
	assert(observer.perception.current(player, &"visual") == null)
	assert(not observer.intervene(barrel, false, true) and not observer.intervene(barrel, true, false))
	print("SIGHT PASS  被锁定时进入，保留最后坐标，未干预不退出")
	# 大幅转向和持续跑动输入不能突破俯仰限制或改变站位。
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(-5000, 5000)
	player.input_source.collect(motion)
	Input.action_press("run")
	Input.action_press("move_forward")
	Input.action_press("hold_breath")
	await get_tree().physics_frame
	assert(absf(angle_difference(5000 * player.input_source.mouse_sensitivity, player.rotation.y)) < 0.0001)
	assert(is_equal_approx(player.camera_rig.pivot.rotation_degrees.x, -30.0))
	assert(player.global_position == barrel.anchor.global_position)
	assert(player.breath.holding and not player.detection.is_detection_enabled(&"breath"))
	Input.action_release("move_forward")
	Input.action_release("run")
	Input.action_release("hold_breath")
	await get_tree().physics_frame
	assert(player.detection.is_detection_enabled(&"breath") and not player.detection.is_detection_enabled(&"visual"))
	assert(_check_bag())
	Input.action_press("hold_breath")
	await get_tree().physics_frame
	# 无窗口模式无法捕获鼠标，直接把映射到 E 的事件送入玩家输入组件。
	var exit_key := InputEventKey.new()
	exit_key.physical_keycode = KEY_E
	exit_key.pressed = true
	player.input_source.collect(exit_key)
	await get_tree().physics_frame
	assert(player.hiding_spot == null and player.breath.holding)
	assert(player.detection.is_detection_enabled(&"visual") and not player.detection.is_detection_enabled(&"breath"))
	assert(player.global_position.is_equal_approx(outside))
	assert(barrel.try_enter(player))
	# 模拟屏息耗尽与长时间停留，隐藏不额外消耗资源。
	var intent := BPlayerIntent.new()
	intent.breath_held = true
	player.update_abilities(intent, 12.0)
	assert(not player.breath.holding and player.detection.is_detection_enabled(&"breath"))
	Input.action_release("hold_breath")
	player.update_abilities(BPlayerIntent.new(), 600.0)
	assert(player.hiding_spot == barrel and not player.detection.is_detection_enabled(&"visual"))
	print("CONTROL PASS  俯仰限位、背包、独立屏息、退出再入和耗尽")
	# 强制退出后仍须保留其他来源的移动限制和静音凭证。
	var lock := player.request_control(self, [&"move"])
	# 独立于隐藏点的声音限制。
	var mute := player.detection.suppress_channels(self, [&"sound"])
	assert(observer.intervene(barrel, true, true))
	assert(not player.can_perform(&"move") and not player.detection.is_detection_enabled(&"sound"))
	assert(player.hiding_spot == null and player.detection.is_detection_enabled(&"visual"))
	# 模拟本次申请时判定组件暂不可用，验证请求操作限制后的失败回滚。
	var detection := player.detection
	player.detection = null
	assert(not barrel.try_enter(player))
	player.detection = detection
	assert(player.can_perform(&"interact") and player.hiding_spot == null)
	assert(not player.can_perform(&"move") and not player.detection.is_detection_enabled(&"sound"))
	player.release_control(lock)
	player.detection.release(mute)
	assert(player.can_perform(&"move") and player.detection.is_detection_enabled(&"sound"))
	assert(barrel.try_enter(player))
	barrel.free()
	assert(player.hiding_spot == null and not player.controls_locked)
	assert(player.detection.is_detection_enabled(&"visual"))
	player.position.x = hay.global_position.x
	assert(hay.try_enter(player))
	assert(not player.detection.is_detection_enabled(&"visual") and not player.detection.is_detection_enabled(&"light"))
	generator.unload_room(&"hiding_check")
	assert(player.hiding_spot == null and player.detection.is_detection_enabled(&"light"))
	generator.load_room(&"hiding_check")
	assert(_snapshot().size() == 2)
	hay = room.get_node("HidingSpot_Haystack")
	assert(hay.try_enter(player))
	# 换房的异常中断来自房间系统，正常按键已被操作权限拦截。
	room.key.interacted.emit(player)
	room.exit_door.interacted.emit(player)
	assert(rooms.get_current_room() != room and not player.controls_locked and player.hiding_spot == null)
	assert(player.detection.is_detection_enabled(&"light"))
	generator.free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(rooms.get_current_room().find_children("*", "BHidingSpot", true, false).is_empty())
	assert(player.can_perform(&"interact") and player.can_perform(&"run"))
	# 卸载隐藏系统后，基础交互与随身背包仍然可用。
	_press_key(KEY_B)
	assert(bag.visible)
	_press_key(KEY_ESCAPE)
	assert(not bag.visible and not player.controls_locked)
	_switch_to(rooms.first_room)
	assert(rooms.get_current_room().find_children("*", "BHidingSpot", true, false).is_empty())
	print("CLEANUP PASS  失败回滚、强退、移除、卸载、换房和可选系统")
	return true
