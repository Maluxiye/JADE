# 脚本中文名：隐藏点生成器
# 脚本类型：Manager
# 脚本作用：开局逐房抽取隐藏布局，换房时装卸当前房间的隐藏点。
# 创建者：Maluxiye

class_name BHidingGenerator
extends Node

## 提供首房、随机房间目录及换房事件。
@export var room_manager: BRoomManager
## 按房间编号保留本局抽取结果。
var _layouts: Dictionary[StringName, BHidingLayout] = {}
## 当前已加载的房间编号，空值表示未生成。
var _loaded: StringName
## 仅用于抽取隐藏点，独立于房间和搜索抽取。
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if not is_instance_valid(room_manager):
		push_error("隐藏点生成器缺少房间管理器。")
		return
	room_manager.room_changed.connect(_on_room_changed)
	if room_manager.get_current_data() != null:
		start_level()


func _on_room_changed(data: BRoomData, number: int) -> void:
	if number == 1:
		start_level()
	else:
		load_room(data.room_id)


func start_level() -> void:
	unload_room(_loaded)
	_layouts.clear()
	# 首房也可能在随机池中登记，仅抽取一次。
	var rooms: Array[BRoomData] = [room_manager.first_room]
	for pool in room_manager.room_types:
		if pool != null:
			rooms.append_array(pool.rooms)
	for data in rooms:
		if data == null or _layouts.has(data.room_id):
			continue
		# 当前房间已就绪，其余房间只在树外读取候选，不触发玩法。
		var current := data == room_manager.get_current_data()
		# 树外临时实例在抽取完毕后立即释放。
		var room: Node = room_manager.get_current_room() if current else null
		if not current and data.scene != null and data.scene.can_instantiate():
			room = data.scene.instantiate()
		if room != null:
			_draw(room, data.room_id)
			if not current:
				room.free()
		else:
			push_error("房间 [%s] 无法读取隐藏配置。" % data.room_id)
	if room_manager.get_current_data() != null:
		load_room(room_manager.get_current_data().room_id)


func _draw(room: Node, id: StringName) -> void:
	# 配置节点直接置于房间根下，子节点均为房间内手摆点。
	var configs := room.find_children("*", "BHidingRoomConfig", false, false)
	if configs.size() != 1:
		push_error("房间 [%s] 需要一个隐藏配置节点，实际有 %d 个。" % [id, configs.size()])
		return
	# 复用房间目录的编号，避免两处配置不一致。
	var config: BHidingRoomConfig = configs[0]
	config.room_id = id
	# 只在有效候选池中进行不放回抽取。
	var points := config.valid_points()
	# 无法满足保底时指出房间及数量，其他房间仍独立抽取。
	var error := config.validate(points)
	if not error.is_empty():
		push_error(error)
		if points.is_empty():
			return
	# 配置有误但尚有可用点时仍保底投放，避免房间失去全部藏身点。
	var minimum := clampi(config.min_count, 1, points.size())
	# 最大投放数不超过有效点数，也不低于修正后的下限。
	var maximum := clampi(config.max_count, minimum, points.size())
	# 本局在该地形中投放的点数。
	var count := _rng.randi_range(minimum, maximum)
	# 仅保存结果，房间重载不再消耗随机数。
	var layout := BHidingLayout.new()
	for i in count:
		# 移出已选点，禁止重复抽中。
		var point: BHidingCandidate = points.pop_at(_rng.randi_range(0, points.size() - 1))
		layout.add(point, point.pick_type(_rng))
	_layouts[id] = layout


func load_room(id: StringName) -> void:
	if not _layouts.has(id) or room_manager.get_current_data() == null \
			or room_manager.get_current_data().room_id != id:
		return
	unload_room(_loaded)
	_layouts[id].spawn(room_manager.get_current_room())
	_loaded = id


func unload_room(id: StringName) -> void:
	if id == _loaded and _layouts.has(id):
		_layouts[id].clear_instances()
		_loaded = &""


func _exit_tree() -> void:
	if is_instance_valid(room_manager) and room_manager.room_changed.is_connected(_on_room_changed):
		room_manager.room_changed.disconnect(_on_room_changed)
	unload_room(_loaded)
	_layouts.clear()
