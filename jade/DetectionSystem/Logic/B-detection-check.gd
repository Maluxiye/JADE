# 脚本中文名：判定盒验证
# 脚本类型：Logic
# 脚本作用：通过实际玩家和房间自动验证通道、事件快照、来源清理和换房。
# 创建者：Maluxiye

class_name BDetectionCheck
extends Node

## 复用白盒中固定观察者的真实节点配置。
const ROOM := preload("res://RoomSystem/Room/room_whitebox.tscn")
## 测试脚本保存本轮声音，不在感知组件内引入历史。
var events: Array[BSenseResult] = []
## 实际游戏入口中的常驻玩家。
@onready var player: BPlayer = $World/Player
## 当前玩家的判定组件。
@onready var boxes := player.detection
## 负责从首房切到下一房的管理器。
@onready var rooms: BRoomManager = $World/RoomSystem
## 本轮临时观察者的感知组件。
var listener: BPerceptionComponent
## 首房出生点上方的无障碍测试位置。
var origin: Vector3


func _ready() -> void:
	# 验证需要点亮的灯笼，独立于主场景的默认装备显示设置。
	player.get_view_camera().get_node("CrystalLantern").show()
	player.set_physics_process(false)
	await rooms.room_changed
	origin = player.global_position + Vector3.UP * 100.0
	await _reset()
	# 第一项通过玩家屏息和步距累计产生三次独立事件。
	player.breath.update(true)
	for i in 3:
		player.position.x += 0.2
		_step()
	await get_tree().physics_frame
	assert(listener.current(player.get_instance_id(), &"breath") == null)
	# 以各自的生成顺序核对位置。
	var sounds := events.duplicate()
	assert(sounds.size() == 3)
	for i in 3:
		assert(sounds[i].position.is_equal_approx(origin + Vector3.RIGHT * 0.2 * (i + 1)))
	player.breath.update(false)
	print("1 PASS  屏息时三次脚步独立记录")

	await _reset()
	# 先衰减再发声，同帧静音并移动双方。
	var half := boxes.apply($A, 0.5, &"sound")
	# 用时间区间确认投递没有改写发声时刻。
	var start := Time.get_ticks_usec() / 1000000.0
	_step()
	# 记录发声返回时的时间上界。
	var end := Time.get_ticks_usec() / 1000000.0
	# 本次静音不应撤回之前的脚步。
	var mute := boxes.apply($B, 0.0, &"sound")
	assert(events.size() == 1)
	listener.position.x += 100
	player.position.x -= 100
	# 晚加入的听者不能收到之前的声音。
	var late := _add_listener()
	await get_tree().process_frame
	sounds = events.duplicate()
	assert(sounds.size() == 1 and sounds[0].position == origin)
	assert(sounds[0].timestamp >= start and sounds[0].timestamp <= end)
	assert(is_equal_approx(sounds[0].strength, 0.5 / 3.5))
	assert(late.targets(&"sound").is_empty())
	late.get_parent().free()
	boxes.release(half)
	boxes.release(mute)
	print("2 PASS  同帧先发声再静音，保留发声时双方快照")

	await _reset()
	mute = boxes.apply($A, 0.0, &"sound")
	_step()
	boxes.release(mute)
	assert(events.is_empty())
	_step()
	assert(events.size() == 1)
	print("3 PASS  静音期间不发声，解除不补发")

	await _reset()
	assert(listener.current(player.get_instance_id(), &"breath") != null)
	# 全程保持重叠，仅改变通道状态。
	var a := boxes.apply($A, 0.0, &"breath")
	await get_tree().physics_frame
	assert(listener.current(player.get_instance_id(), &"breath") == null)
	boxes.release(a)
	await get_tree().physics_frame
	assert(listener.current(player.get_instance_id(), &"breath") != null)
	print("4 PASS  静止重叠时停止和恢复气息")

	await _reset()
	# 覆盖先解除任一来源、重复释放及来源离场三种路径。
	for order in 3:
		a = boxes.apply($A, 0.0)
		# 独立的屏息来源，不受整体抑制撤销顺序影响。
		var other := boxes.apply($B, 0.0, &"breath")
		if order == 1:
			boxes.release(other)
			boxes.release(other)
			assert(not _emitting(&"breath") and not _emitting(&"visual"))
		if order == 2:
			boxes.apply($A, 0.0, &"light")
			$A.free()
		else:
			boxes.release(a)
		assert(_emitting(&"visual") and _emitting(&"light") and _emitting(&"sound"))
		assert(_emitting(&"breath") == (order == 1))
		boxes.release(other)
		assert(_emitting(&"breath"))
	print("5–7 PASS  多来源、重复释放与离场")

	await _reset()
	var b := boxes.apply($B, 0.0, &"light")
	boxes.boxes[&"lamp"].lamp.hide()
	boxes.release(b)
	assert(not _emitting(&"light"))
	boxes.boxes[&"lamp"].lamp.show()
	assert(_emitting(&"light"))
	print("8 PASS  光源按当前灯笼状态恢复")

	await _reset()
	# 保存最后一次视觉记录，与移动后的其他线索比较。
	var seen := listener.current(player.get_instance_id(), &"visual")
	# 缓存原始值，避免通过同一对象比较自身。
	var old_point := seen.position
	b = boxes.apply($B, 0.0, &"visual")
	player.position.x += 1
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(listener.current(player.get_instance_id(), &"visual") == null)
	assert(listener.current(player.get_instance_id(), &"light") != null and listener.current(player.get_instance_id(), &"breath") != null)
	assert(seen.position == old_point)
	boxes.release(b)
	print("9 PASS  实时视觉丢失，历史坐标不跟随目标")

	await _reset()
	# 同一来源多次衰减，完全阻断优先，基础强度变化不被重置。
	a = boxes.apply($B, 0.5, &"sound")
	b = boxes.apply($B, 0.5, &"sound")
	assert(boxes.boxes[&"steps"].effective_strength() == 0.25)
	mute = boxes.apply(self, 0.0, &"sound")
	boxes.release(a)
	assert(not _emitting(&"sound"))
	boxes.boxes[&"steps"].base_strength = 0.0
	boxes.release(mute)
	_step()
	assert(events.is_empty())
	boxes.boxes[&"steps"].base_strength = 1.0
	assert(boxes.boxes[&"steps"].effective_strength() == 0.5)
	boxes.release(b)
	listener.boxes[&"sound"].threshold = 1.0
	_step()
	assert(events.is_empty())
	print("STRENGTH PASS  倍率、完全阻断、基础值和听觉阈值")

	await _reset()
	# 使用房间真实交互信号，经钥匙和门进入下一间。
	var old_room := rooms.get_current_room()
	boxes.apply(old_room, 0.0, &"sound")
	old_room.key.interacted.emit(player)
	old_room.exit_door.interacted.emit(player)
	assert(rooms.get_current_room() != old_room and not listener.is_inside_tree())
	assert(_emitting(&"sound"))
	listener = _add_listener()
	player.footsteps.landed.emit(player.global_position)
	assert(events.size() == 1)
	listener.get_parent().free()
	_step()
	# 移除可选组件后，屏息和步距仍由玩家独立处理。
	boxes.free()
	player.breath.update(true)
	_step()
	player.set_physics_process(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("ROOM PASS  换房、落地、移除听者及可选组件")
	print("DETECTION SYSTEM PASS")
	get_tree().quit()


func _reset() -> void:
	if is_instance_valid(listener):
		listener.get_parent().free()
	events.clear()
	player.teleport_to(Transform3D(Basis.IDENTITY, origin))
	listener = _add_listener()
	for i in 4:
		await get_tree().physics_frame
	for channel in [&"visual", &"sound", &"breath", &"light"]:
		assert(_emitting(channel))


func _add_listener() -> BPerceptionComponent:
	# 只取红球实例，不把额外白盒房间加入场景树。
	var fixture := ROOM.instantiate()
	# 让观察者成为感知组件的直属父节点。
	var actor: Node3D = fixture.get_node("Observer")
	fixture.remove_child(actor)
	fixture.free()
	rooms.get_current_room().add_child(actor)
	actor.global_transform = Transform3D(Basis.IDENTITY, player.global_position + Vector3(0, 1.5, 2))
	# 新版按发声瞬间同步通知，接收者自行保留快照。
	var receiver: BPerceptionComponent = actor.get_node("Perception")
	receiver.sensed_event.connect(_record)
	return receiver


func _record(event: BSenseResult) -> void:
	events.append(event)


func _emitting(channel: StringName) -> bool:
	return not boxes.active_areas(channel).is_empty()


func _step() -> void:
	# 通过真实的脚步组件提交恰好一步的移动结果。
	var result := BMotionResult.new()
	result.position = player.global_position
	result.ground_distance = player.footsteps.stride
	player.footsteps.update(result)
