# 脚本中文名：判定盒验证
# 脚本类型：Logic
# 脚本作用：通过实际玩家和房间自动验证通道、事件快照、来源清理和换房。
# 创建者：Maluxiye

class_name BDetectionCheck
extends Node

## 每项测试创建全新的听者以隔离历史。
const RECEIVER := preload("res://DetectionSystem/monster_perception.tscn")
## 实际游戏入口中的常驻玩家。
@onready var player: BPlayer = $World/Player
## 当前玩家的判定组件。
@onready var boxes := player.detection
## 负责从首房切到下一房的管理器。
@onready var rooms: BRoomManager = $World/RoomSystem
## 用于切换同步和延迟投递。
@onready var dispatcher: BRoomSoundDispatcher = $World/RoomSoundDispatcher
## 每项测试使用的接收者。
var listener: BMonsterPerception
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
	assert(listener.current(player, &"breath") == null)
	# 以各自的生成顺序核对位置。
	var sounds := _records(&"sound")
	assert(sounds.size() == 3)
	for i in 3:
		assert(sounds[i].position.is_equal_approx(origin + Vector3.RIGHT * 0.2 * (i + 1)))
	player.breath.update(false)
	print("1 PASS  屏息时三次脚步独立记录")

	await _reset()
	dispatcher.deferred_delivery = true
	# 先衰减再发声，同帧静音并移动双方。
	var half := boxes.suppress_channels($A, [&"sound"], 0.5)
	# 用时间区间确认投递没有改写发声时刻。
	var start := Time.get_ticks_msec()
	_step()
	# 记录发声返回时的时间上界。
	var end := Time.get_ticks_msec()
	# 本次静音不应撤回之前的脚步。
	var mute := boxes.suppress_channels($B, [&"sound"])
	assert(_records(&"sound").is_empty())
	listener.position.x += 100
	player.position.x -= 100
	# 晚加入的听者不能收到之前的声音。
	var late := _add_listener()
	await get_tree().process_frame
	await get_tree().process_frame
	sounds = _records(&"sound")
	assert(sounds.size() == 1 and sounds[0].position == origin)
	assert(sounds[0].time_ms >= start and sounds[0].time_ms <= end and sounds[0].strength == 0.5)
	for clue in late.recent():
		assert(clue.channel != &"sound")
	late.free()
	boxes.release(half)
	boxes.release(mute)
	print("2 PASS  同帧先发声再静音，延迟投递保留双方快照")

	await _reset()
	mute = boxes.suppress_channels($A, [&"sound"])
	_step()
	boxes.release(mute)
	assert(_records(&"sound").is_empty())
	_step()
	assert(_records(&"sound").size() == 1)
	print("3 PASS  静音期间不发声，解除不补发")

	await _reset()
	assert(listener.current(player, &"breath") != null)
	# 全程保持重叠，仅改变通道状态。
	var a := boxes.suppress_channels($A, [&"breath"])
	await get_tree().physics_frame
	assert(listener.current(player, &"breath") == null)
	boxes.release(a)
	await get_tree().physics_frame
	assert(listener.current(player, &"breath") != null)
	print("4 PASS  静止重叠时停止和恢复气息")

	await _reset()
	a = boxes.suppress_channels($A, [&"visual", &"sound", &"breath"])
	# 第二个独立来源只影响气息。
	var b := boxes.suppress_channels($B, [&"breath"])
	boxes.release(a)
	assert(not boxes.is_detection_enabled(&"breath") and boxes.is_detection_enabled(&"visual"))
	boxes.release(b)
	assert(boxes.is_detection_enabled(&"breath"))
	print("5 PASS  先解除 A，B 仍有效")

	await _reset()
	a = boxes.suppress_channels($A, [&"visual", &"sound", &"breath"])
	b = boxes.suppress_channels($B, [&"breath"])
	boxes.release(b)
	boxes.release(b)
	for channel in [&"visual", &"sound", &"breath"]:
		assert(not boxes.is_detection_enabled(channel))
	boxes.release(a)
	print("6 PASS  先解除 B，重复释放不影响 A")

	await _reset()
	boxes.suppress_channels($A, [&"visual", &"sound", &"breath"])
	boxes.suppress_channels($A, [&"light"])
	b = boxes.suppress_channels($B, [&"breath"])
	$A.free()
	for channel in [&"visual", &"sound", &"light"]:
		assert(boxes.is_detection_enabled(channel))
	assert(not boxes.is_detection_enabled(&"breath"))
	boxes.release(b)
	print("7 PASS  移除 A 只回收 A 的全部凭证")

	await _reset()
	b = boxes.suppress_channels($B, [&"light"])
	boxes.light.lantern.hide()
	boxes.release(b)
	assert(not boxes.is_detection_enabled(&"light"))
	boxes.light.lantern.show()
	assert(boxes.is_detection_enabled(&"light"))
	print("8 PASS  光源按当前灯笼状态恢复")

	await _reset()
	# 保存最后一次视觉记录，与移动后的其他线索比较。
	var seen: BClueRecord = _records(&"visual").back()
	# 缓存原始值，避免通过同一对象比较自身。
	var old_point := seen.position
	b = boxes.suppress_channels($B, [&"visual"])
	player.position.x += 1
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(listener.current(player, &"visual") == null)
	assert(listener.current(player, &"light") != null and listener.current(player, &"breath") != null)
	assert(_records(&"visual").back() == seen and seen.position == old_point)
	boxes.release(b)
	print("9 PASS  实时视觉丢失，历史坐标不跟随目标")

	await _reset()
	# 同一来源多次衰减，完全阻断优先，基础强度变化不被重置。
	a = boxes.suppress_channels($B, [&"sound"], 0.5)
	b = boxes.suppress_channels($B, [&"sound"], 0.5)
	assert(boxes.sound.effective_strength() == 0.25)
	mute = boxes.suppress_channels(self, [&"sound"])
	boxes.release(a)
	assert(not boxes.is_detection_enabled(&"sound"))
	boxes.sound.base_strength = 0.0
	boxes.release(mute)
	_step()
	assert(_records(&"sound").is_empty())
	boxes.sound.base_strength = 1.0
	assert(boxes.sound.effective_strength() == 0.5)
	boxes.release(b)
	listener.hearing_threshold = 1.0
	_step()
	assert(_records(&"sound").is_empty())
	print("STRENGTH PASS  倍率、完全阻断、基础值和听觉阈值")

	await _reset()
	# 使用房间真实交互信号，经钥匙和门进入下一间。
	var old_room := rooms.get_current_room()
	boxes.suppress_channels(old_room, [&"sound"])
	old_room.key.interacted.emit(player)
	old_room.exit_door.interacted.emit(player)
	assert(rooms.get_current_room() != old_room and not listener.is_inside_tree())
	assert(boxes.is_detection_enabled(&"sound"))
	listener = _add_listener()
	player.footsteps.landed.emit(player.global_position)
	assert(_records(&"sound").size() == 1)
	listener.free()
	dispatcher.free()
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
		listener.free()
	dispatcher.deferred_delivery = false
	player.teleport_to(Transform3D(Basis.IDENTITY, origin))
	listener = _add_listener()
	for i in 4:
		await get_tree().physics_frame
	for channel in [&"visual", &"sound", &"breath", &"light"]:
		assert(boxes.is_detection_enabled(channel))


func _add_listener() -> BMonsterPerception:
	# 位于玩家正前方两米，朝向玩家。
	var receiver: BMonsterPerception = RECEIVER.instantiate()
	rooms.get_current_room().add_child(receiver)
	receiver.global_transform = Transform3D(Basis.IDENTITY, player.global_position + Vector3(0, 1.5, 2))
	return receiver


func _step() -> void:
	# 通过真实的脚步组件提交恰好一步的移动结果。
	var result := BMotionResult.new()
	result.position = player.global_position
	result.ground_distance = player.footsteps.stride
	player.footsteps.update(result)


func _records(channel: StringName) -> Array[BClueRecord]:
	return listener.recent().filter(func(record: BClueRecord): return record.channel == channel)
