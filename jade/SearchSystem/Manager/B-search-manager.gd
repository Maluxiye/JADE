# 脚本中文名：搜索管理器
# 脚本类型：Manager
# 脚本作用：按房间生成并绑定容器，协调搜索计时、操作限制和物资存取。
# 创建者：Maluxiye

class_name BSearchManager
extends Node

## 探索场景中接受搜索操作的角色。
@export var player: BPlayer
## 提供当前房间及换房通知的管理器。
@export var room_manager: BRoomManager
## 当前房间由本系统生成的容器，退出系统时一并清理。
var _chests: Array[BItemChest] = []
## 本玩家用于接收和存放物资的背包。
var _bag: BPlayerBackpack
## 当前搜索目标，空值表示处于探索状态。
var _target: BItemChest
## 本次尝试累计的等待秒数，取消时清零。
var _elapsed := 0.0
## 本次搜索独立持有的操作限制和鼠标申请。
var _token: BControlToken
## 本系统管理的搜索与双栏物品界面。
@onready var panel: BItemPanel = $ItemPanel


func _ready() -> void:
	set_process(false)
	if not is_instance_valid(player) or not is_instance_valid(room_manager):
		push_error("SearchSystem 缺少玩家或房间管理器引用")
		return
	if not player.is_node_ready():
		await player.ready
	_bag = player.backpack
	if not is_instance_valid(_bag):
		push_error("搜索所需的玩家背包未就绪")
		return
	panel.close_requested.connect(close)
	panel.transfer_requested.connect(_transfer)
	_bag.weight_changed.connect(panel.update_weight)
	player.tree_exiting.connect(close)
	room_manager.room_changed.connect(_on_room_changed)
	_bind_room(room_manager.get_current_room())


func _on_room_changed(_data: BRoomData, _number: int) -> void:
	close()
	_bind_room(room_manager.get_current_room())


func _bind_room(room: BRoom) -> void:
	if not is_instance_valid(room):
		return
	_chests = BSearchPoint.populate(room, GameManager.item_database, RandomNumberGenerator.new())
	for chest in _chests:
		chest.interacted.connect(_on_interacted.bind(chest))


func _on_interacted(actor: BPlayer, chest: BItemChest) -> void:
	if actor == player:
		start(chest)


func start(chest: BItemChest) -> void:
	if not is_instance_valid(player) or not is_instance_valid(_bag) or not player.can_perform(&"interact"):
		return
	if _target != null or not is_instance_valid(chest) or chest.inventory == null or not chest.can_interact(player):
		return
	if not chest.is_in_range(player.get_interaction_origin().global_position):
		return
	_token = player.request_control(self, [&"move", &"look", &"interact"], true)
	if _token == null:
		return
	_target = chest
	_target.tree_exiting.connect(close)
	set_process(true)
	if chest.searched:
		_reveal()
	else:
		panel.show_waiting()


func _target_in_range() -> bool:
	return is_instance_valid(player) and is_instance_valid(_target) \
		and _target.can_interact(player) \
		and _target.is_in_range(player.get_interaction_origin().global_position)


func _process(delta: float) -> void:
	if not _target_in_range():
		close()
		return
	if _target.searched:
		return
	_elapsed += delta
	if _elapsed >= _target.duration:
		_target.searched = true
		_reveal()
	else:
		panel.animate_waiting(_elapsed)


func _reveal() -> void:
	panel.update_weight(_bag.get_current_weight(), _bag.max_weight)
	panel.show_items(_target.interaction_prompt, _target.inventory, _bag.inventory)


func _transfer(id: StringName, taking: bool, whole: bool) -> void:
	if not _target_in_range():
		close()
		return
	if not _target.searched:
		return
	# 按请求方向查询来源库存中该物品的可用数量。
	var source := _target.inventory if taking else _bag.inventory
	# 普通点击取一件，Ctrl 点击取整组。
	var count: int = source.get_items().get(id, 0) if whole else 1
	# 背包组件负责负重与原子转移，界面仅展示结果。
	var moved := 0
	# 仅在背包拒绝接收有效物资时提示负重不足。
	var overweight := false
	if taking:
		moved = _bag.try_take_from(_target.inventory, id, count)
		if moved == 0 and count > 0 and GameManager.item_database.has_item(id):
			overweight = not _bag.can_receive(id, count)
	else:
		moved = _bag.try_store_to(_target.inventory, id, count)
	panel.show_result(id, taking, moved, overweight)


func close() -> void:
	if _token == null:
		return
	set_process(false)
	if is_instance_valid(_target):
		_target.tree_exiting.disconnect(close)
	_target = null
	_elapsed = 0.0
	panel.dismiss()
	if is_instance_valid(player):
		player.release_control(_token)
	_token = null


func _exit_tree() -> void:
	close()
	if is_instance_valid(room_manager) and room_manager.room_changed.is_connected(_on_room_changed):
		room_manager.room_changed.disconnect(_on_room_changed)
	for chest in _chests:
		if is_instance_valid(chest) and chest.is_inside_tree():
			chest.queue_free()
