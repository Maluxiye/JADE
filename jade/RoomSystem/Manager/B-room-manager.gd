# 脚本中文名：房间管理器
# 脚本类型：Manager
# 脚本作用：协调单局房间的加载、交互、单向切换和撤离结算。
# 创建者：Maluxiye

class_name BRoomManager
extends Node

signal room_changed(room: BRoomData, room_number: int)
signal feedback_requested(message: String)
signal run_extracted(room_count: int)

## 标识本局处于空闲、进行中、切换房间或已撤离状态。
enum RunState { IDLE, ACTIVE, SWITCHING, EXTRACTED }

## 挂载当前房间实例的父节点。
@export var room_container: Node3D
## 进入房间时要移动到出生点的玩家角色。
@export var player: BPlayer
## 每局开始时固定加载的战斗房间。
@export var first_room: BRoomData
## 随机选择后续房间时使用的类型、权重和地形配置。
@export var room_types: Array[BRoomTypeData] = []
## 是否在管理器就绪后自动开始一局。
@export var auto_start: bool = false
## 用于在撤离时关闭交互并在重新开局时恢复交互。
@export var interaction_manager: BInteractionManager

## 当前流程状态，用于判断能否开局、切换房间或响应交互。
var _state: RunState = RunState.IDLE
## 当前已加载并负责接收交互的房间实例。
var _room: BRoom
## 当前实例对应的目录配置，供稍后挂载的房间玩法同步。
var _room_data: BRoomData
## 当前房间在本局中的序号。
var _room_number := 0
## 抽取下一间房间的类型和地形时使用的随机数生成器。
var _rng := RandomNumberGenerator.new()


## 启用自动开局时，节点就绪后延迟启动本局。
func _ready() -> void:
	if auto_start:
		start_run.call_deferred()


## 返回当前的单局流程状态。
func get_run_state() -> RunState:
	return _state


## 供场景中的玩法管理器查询已加载的房间，开局前为空。
func get_current_room() -> BRoom:
	return _room


func get_current_data() -> BRoomData:
	return _room_data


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


## 只接受当前房间和本局玩家的请求。
func _can_receive(actor: BPlayer, room: BRoom) -> bool:
	return _state == RunState.ACTIVE and actor == player and room == _room


func _on_key_interacted(actor: BPlayer, room: BRoom) -> void:
	if _can_receive(actor, room) and room.pick_up_key():
		feedback_requested.emit("出口已解锁")


func _on_door_interacted(actor: BPlayer, room: BRoom) -> void:
	if not _can_receive(actor, room):
		return
	if not room.is_exit_unlocked():
		feedback_requested.emit("需要本房钥匙")
		return
	_advance()


func _on_extraction_interacted(actor: BPlayer, room: BRoom) -> void:
	if not _can_receive(actor, room):
		return
	_state = RunState.EXTRACTED
	if is_instance_valid(interaction_manager):
		interaction_manager.interaction_enabled = false
	run_extracted.emit(_room_number)


## 校验随机房间目录，抽取并加载下一间房间。
func _advance() -> bool:
	# 房间目录的校验结果，非空时停止切换并反馈原因。
	var error := BRoomSelection.get_catalog_error(room_types, first_room)
	if not error.is_empty():
		return _report_failure(error)
	# 随机抽中的下一个房间配置，无可用房间时为空。
	var next_room := BRoomSelection.pick_next(room_types, _rng)
	if next_room == null:
		return _report_failure("没有可抽取的房间地形。")
	return _load_room(next_room, _room_number + 1)


## 校验目标房间后切换场景并将玩家移至出生点，校验失败时恢复此前的流程状态。
func _load_room(data: BRoomData, room_number: int) -> bool:
	# 切换前的流程状态，加载失败时用于恢复。
	var previous_state := _state
	_state = RunState.SWITCHING
	if data.room_id.is_empty() or data.scene == null or not data.scene.can_instantiate():
		_state = previous_state
		return _report_failure("房间 [%s] 缺少有效的 ID 或场景。" % data.room_id)

	# 新场景实例化得到的根节点，尚未检查脚本类型。
	var instance := data.scene.instantiate()
	# 尝试转换为房间脚本的根节点，用于检查房间配置。
	var candidate := instance as BRoom
	# 新房间加载失败的原因，默认提示根节点缺少房间脚本。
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
	candidate.key.interacted.connect(_on_key_interacted.bind(candidate))
	candidate.exit_door.interacted.connect(_on_door_interacted.bind(candidate))
	if candidate.extraction_point != null:
		candidate.extraction_point.interacted.connect(_on_extraction_interacted.bind(candidate))
	room_container.add_child(candidate)
	player.teleport_to(candidate.player_spawn.global_transform)
	_room = candidate
	_room_data = data
	_room_number = room_number
	_state = RunState.ACTIVE
	if previous_state == RunState.EXTRACTED and is_instance_valid(interaction_manager):
		interaction_manager.interaction_enabled = true
	room_changed.emit(data, _room_number)
	return true


## 记录警告并发出反馈信号，统一返回失败。
func _report_failure(message: String) -> bool:
	push_warning(message)
	feedback_requested.emit(message)
	return false
