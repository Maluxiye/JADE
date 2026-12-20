# 脚本中文名：房间管理器
# 脚本类型：Manager
# 脚本作用：协调单局房间的加载、交互、单向切换和撤离结算。
# 创建者：Maluxiye

class_name BRoomManager
extends Node

signal room_changed(room: BRoomData, room_number: int)
signal feedback_requested(message: String)
signal run_extracted(room_count: int)

enum RunState { IDLE, ACTIVE, SWITCHING, EXTRACTED }

@export var room_container: Node3D
@export var player: CharacterBody3D
@export var first_room: BRoomData
@export var room_types: Array[BRoomTypeData] = []
@export var auto_start: bool = false
@export_flags_3d_physics var obstruction_mask: int = 1

var _state: RunState = RunState.IDLE
var _room: BRoom
var _room_number := 0
var _rng := RandomNumberGenerator.new()


## 启用自动开局时，节点就绪后延迟启动本局。
func _ready() -> void:
	if auto_start:
		start_run.call_deferred()


## 返回当前的单局流程状态。
func get_run_state() -> RunState:
	return _state


## 在空闲或已撤离时校验场景依赖和首房配置，并加载首个战斗房。
func start_run() -> bool:
	if _state != RunState.IDLE and _state != RunState.EXTRACTED:
		return false
	if not is_instance_valid(room_container) or not room_container.is_inside_tree():
		return _report_failure("缺少已进入场景树的房间容器。")
	if not is_instance_valid(player) or not player.is_inside_tree():
		return _report_failure("缺少已进入场景树的玩家。")
	if first_room == null or first_room.room_type != BRoomData.RoomType.COMBAT:
		return _report_failure("请配置作为首房的战斗房。")
	return _load_room(first_room, 1)


## 在玩家的物理帧内查询，以玩家视点作为距离和遮挡检测的起点。
func get_interaction_target(origin: Vector3) -> BRoomInteractable:
	if _state != RunState.ACTIVE or not is_instance_valid(_room):
		return null
	return _room.get_interaction_target(origin, player.get_rid(), obstruction_mask)


## 返回当前交互目标的提示，没有目标时返回空字符串。
func get_interaction_prompt(origin: Vector3) -> String:
	var target := get_interaction_target(origin)
	return _room.get_prompt(target) if target != null else ""


## 一次按键提交一次请求。重新检查当前目标，使旧房或已离开范围的请求失效。
func interact(target: BRoomInteractable, origin: Vector3) -> bool:
	if not is_instance_valid(target) or target != get_interaction_target(origin):
		return false
	match target.action:
		BRoomInteractable.Action.PICKUP:
			if _room.pick_up_key():
				feedback_requested.emit("出口已解锁")
				return true
		BRoomInteractable.Action.OPEN_DOOR:
			if not _room.is_exit_unlocked():
				feedback_requested.emit("需要本房钥匙")
				return false
			return _advance()
		BRoomInteractable.Action.EXTRACT:
			_state = RunState.EXTRACTED
			run_extracted.emit(_room_number)
			return true
	return false


## 校验随机房间目录，抽取并加载下一间房间。
func _advance() -> bool:
	var error := BRoomSelection.get_catalog_error(room_types, first_room)
	if not error.is_empty():
		return _report_failure(error)
	var next_room := BRoomSelection.pick_next(room_types, _rng)
	if next_room == null:
		return _report_failure("没有可抽取的房间地形。")
	return _load_room(next_room, _room_number + 1)


## 校验目标房间后切换场景并将玩家移至出生点，校验失败时恢复此前的流程状态。
func _load_room(data: BRoomData, room_number: int) -> bool:
	var previous_state := _state
	_state = RunState.SWITCHING
	if data.room_id.is_empty() or data.scene == null or not data.scene.can_instantiate():
		_state = previous_state
		return _report_failure("房间 [%s] 缺少有效的 ID 或场景。" % data.room_id)

	var instance := data.scene.instantiate()
	var candidate := instance as BRoom
	var error := "根节点缺少 BRoom 脚本。"
	if candidate != null:
		error = candidate.get_setup_error(data.room_type)
	if not error.is_empty():
		if instance != null:
			instance.free()
		_state = previous_state
		return _report_failure("房间 [%s] %s" % [data.room_id, error])

	if is_instance_valid(_room):
		_room.get_parent().remove_child(_room)
		_room.queue_free()
	candidate.reset_visit()
	room_container.add_child(candidate)
	player.global_transform = candidate.player_spawn.global_transform
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_room = candidate
	_room_number = room_number
	_state = RunState.ACTIVE
	room_changed.emit(data, _room_number)
	return true


## 记录警告并发出反馈信号，统一返回失败。
func _report_failure(message: String) -> bool:
	push_warning(message)
	feedback_requested.emit(message)
	return false
