# 脚本中文名：房间声音分发器
# 脚本类型：Manager
# 脚本作用：在发声时筛选当前房间的听者并固定各自的位置。
# 创建者：Maluxiye

class_name BRoomSoundDispatcher
extends Node

## 由组装场景指定的常驻声源，其他声源也可将事件连接到 dispatch。
@export var emitter: BSoundArea
## 换房时直接读取当前房间，避免继续投递到旧房间。
@export var room_manager: BRoomManager
## 独立场景没有房间管理器时使用的听者范围。
@export var room_root: Node
## 测试延迟处理，候选听者和位置仍以发声时为准。
@export var deferred_delivery := false


func _ready() -> void:
	if is_instance_valid(emitter):
		emitter.sound_emitted.connect(dispatch)


func _exit_tree() -> void:
	if is_instance_valid(emitter) and emitter.sound_emitted.is_connected(dispatch):
		emitter.sound_emitted.disconnect(dispatch)


func dispatch(event: BSoundEvent) -> void:
	# 先固定全部候选和坐标，再开始任何听觉回调。
	var room := room_manager.get_current_room() if is_instance_valid(room_manager) else room_root
	if not is_instance_valid(room) or not room.is_inside_tree():
		return
	# 按听者对象记录其发声瞬间的世界坐标。
	var listeners: Dictionary[BMonsterPerception, Vector3] = {}
	for listener in get_tree().get_nodes_in_group(BMonsterPerception.LISTENERS):
		if listener is BMonsterPerception and room.is_ancestor_of(listener):
			listeners[listener as BMonsterPerception] = listener.global_position
	for listener in listeners:
		if deferred_delivery:
			_deliver.call_deferred(listener, listeners[listener], event)
		else:
			_deliver(listener, listeners[listener], event)


func _deliver(listener: BMonsterPerception, point: Vector3, event: BSoundEvent) -> void:
	if is_inside_tree() and is_instance_valid(listener) and listener.is_inside_tree():
		listener.receive(event, point)
