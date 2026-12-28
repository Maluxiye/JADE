# 脚本中文名：物品系统验证
# 脚本类型：Logic
# 脚本作用：提供双宝箱验证场景并检查配置和库存交互。
# 创建者：Maluxiye

class_name BItemCheck
extends Node

## 库存和面板测试使用的药水 ID。
const POTION := &"10001"
## 验证场景中持有背包的玩家。
@onready var player: BPlayer = $Player
## 独立于玩家的场景级搜索管理器。
@onready var search: BSearchManager = $SearchSystem
## 分别统计两个测试库存发出的内容变更信号次数。
var changes := [0, 0]


func _ready() -> void:
	player.backpack.try_receive(POTION, 3)
	if "--check-items" in OS.get_cmdline_user_args():
		await $RoomSystem.room_changed
		await get_tree().physics_frame
		if not OS.is_debug_build() or not _check_database() or not _check_inventory() or not _check_generation() or not await _check_panel():
			push_error("ITEM SYSTEM FAILED")
			get_tree().quit(1)
			return
		print("ITEM SYSTEM PASS")
		get_tree().quit()


func _check_database() -> bool:
	# 独立的测试数据库，避免异常数据影响游戏物品表。
	var db := BItemDatabase.new()
	assert(db.load_csv())
	# 用于验证前导零 ID 和含逗号描述的矿石样例。
	var ore := db.get_item(&"001")
	assert(ore.description == "未经提炼的矿石, 可用于锻造。")
	assert(db.get_icon(&"001") != db.get_icon(POTION))
	# 构造测试物品表时共用的表头。
	var header := "item_id,item_name,category,rarity,base_value,icon_path,description\n"
	# 用于构造重复 ID 情况的合法记录。
	var valid := "1,测试,材料,,0,,\n"
	# 本次测试写入临时物品表的路径。
	var path := "user://item-test-%s.csv" % Time.get_ticks_usec()
	for csv in [header + valid + valid, "item_id\n1", header + "1,x,y,,-1,,", header + "1,x,y,,abc,,"]:
		# 用于写入异常 CSV 样例的文件句柄。
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(csv)
		file.close()
		assert(not db.load_csv(path))
		assert(db.get_item(&"001") == ore and not db.has_item(&"1"))
	# 用于写入图标路径失效样例的文件句柄。
	var fixture := FileAccess.open(path, FileAccess.WRITE)
	fixture.store_string(header + "1,x,y,,,res://missing-item.svg,")
	fixture.close()
	assert(db.load_csv(path) and db.get_icon(&"1") == load(BItemDatabase.DEFAULT_ICON))
	DirAccess.remove_absolute(path)
	return true


func _check_inventory() -> bool:
	# 转移测试中提供物品的库存。
	var a := BInventory.new(GameManager.item_database)
	# 转移测试中接收物品的库存。
	var b := BInventory.new(GameManager.item_database)
	assert(a.add_item(POTION, 2) == 2)
	a.get_items().clear()
	a.contents_changed.connect(func():
		changes[0] += 1
		assert(b.get_items()[POTION] == 1 and a.get_items()[POTION] == 1)
	, CONNECT_ONE_SHOT)
	b.contents_changed.connect(func(): changes[1] += 1)
	for n in [-1, 0, 3]:
		assert(a.transfer_to(b, POTION, n) == 0)
	assert(a.transfer_to(null, POTION, 1) == 0)
	assert(a.transfer_to(a, POTION, 1) == 0)
	assert(a.transfer_to(b, &"unknown", 1) == 0)
	assert(changes == [0, 0])
	assert(a.transfer_to(b, POTION, 1) == 1)
	assert(changes == [1, 1])
	assert(a.remove_item(POTION, 2) == 0 and a.remove_item(POTION, 1) == 1)
	return true


func _check_panel() -> bool:
	# 战斗房 A 的普通容器。
	var a: BItemChest = $RoomContainer.get_child(0).get_node("ChestA/Chest")
	# 高价值容器用于检查切换目标。
	var b: BItemChest = $RoomContainer.get_child(0).get_node("ChestB/Chest")
	# 使用探索场景提供的真实面板。
	var panel := search.panel
	assert(not a.rare and b.rare and a.inventory != b.inventory)
	# 中断前的初始库存。
	var original := a.inventory.get_items()
	# 中断前的总耗时，单位为秒。
	var duration := a.duration
	assert(not original.is_empty() and not b.inventory.get_items().is_empty())
	player.global_position.z = a.global_position.z
	# 仅禁止移动时仍可搜索，离开范围后原限制应继续有效。
	var freeze := player.request_control(self, [&"move"])
	a.interact(player)
	assert(panel.visible)
	search._process(duration * 0.6)
	player.global_position.z += 5.0
	search._process(duration)
	assert(not panel.visible and not a.searched and not player.can_perform(&"move"))
	assert(player.can_perform(&"look") and player.can_perform(&"interact"))
	player.release_control(freeze)
	player.global_position.z = a.global_position.z
	$InteractionSystem.try_interact(player, player.get_interaction_origin())
	assert(panel.visible and not a.searched and panel.left.get_child_count() == 0)
	search._process(duration * 0.6)
	assert(player.controls_locked and not player.can_perform(&"move"))
	panel.get_node("%Cancel").pressed.emit()
	assert(not panel.visible and not a.searched and not player.controls_locked)
	player.global_position.z = a.global_position.z
	a.interact(player)
	search._process(duration * 0.6)
	assert(not a.searched and a.duration == duration and a.inventory.get_items() == original)
	player.set_monster_locked(self, true)
	await get_tree().create_timer(duration * 0.4 + 0.1).timeout
	assert(player.controls_locked and a.searched and panel.left.get_child_count() == original.size())
	assert(player.get_node("PlayerHUD/Warning").is_visible_in_tree())
	player.set_monster_locked(self, false)
	panel.get_node("%Close").pressed.emit()
	player.global_position.z = a.global_position.z
	a.interact(player)
	assert(panel.left.get_child_count() == original.size())
	# 剩余两千克时各项单独可放入，但整批应原子拒绝。
	player.backpack.max_weight = 5
	assert(player.backpack.can_receive(POTION, 1) and player.backpack.can_receive(&"001", 1))
	assert(not player.backpack.inventory.add_batch({POTION: 1, &"001": 1}))
	assert(player.backpack.get_current_weight() == 3)
	player.backpack.max_weight = 0
	assert(player.backpack.inventory.add_item(POTION, 1) == 0)
	assert(a.inventory.transfer_to(player.backpack.inventory, original.keys()[0], 1) == 0)
	assert(player.backpack.is_overweight() and player.backpack.get_remaining_weight() == 0)
	assert(player.backpack.try_receive(POTION, 1) == 0)
	assert(panel.get_node("%Backpack").text == "背包  3 / 0 kg")
	panel.left.get_child(0).pressed.emit()
	assert(a.inventory.get_items() == original and player.backpack.get_current_weight() == 3)
	assert(panel.status.text.contains("负重不足"))
	player.backpack.max_weight = 100
	# 操作前双方总重量，单位为千克。
	var total := a.inventory.total_weight() + player.backpack.get_current_weight()
	_set_ctrl(true)
	for i in original.size():
		panel.left.get_child(0).pressed.emit()
	_set_ctrl(false)
	assert(a.inventory.get_items().is_empty() and player.backpack.get_current_weight() == total)
	panel.get_node("%Close").pressed.emit()
	player.global_position.z = a.global_position.z
	a.interact(player)
	assert(panel.left.get_child_count() == 0 and panel.right.get_child_count() > 0)
	# 背包首行为初始药水，验证单件和整组存入。
	var potions: int = player.backpack.inventory.get_items()[POTION]
	panel.right.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == 1 and player.backpack.inventory.get_items()[POTION] == potions - 1)
	_set_ctrl(true)
	panel.right.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == potions and not player.backpack.inventory.get_items().has(POTION))
	player.backpack.max_weight = player.backpack.get_current_weight() + 1
	panel.left.get_child(0).pressed.emit()
	assert(panel.status.text.contains("负重不足") and a.inventory.get_items()[POTION] == potions)
	_set_ctrl(false)
	panel.left.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == potions - 1 and player.backpack.inventory.get_items()[POTION] == 1)
	assert(a.inventory.total_weight() + player.backpack.get_current_weight() == total)
	# 点击前已经超距时立即拒绝，重新进入仍显示剩余物资。
	player.global_position.z += 5.0
	panel.left.get_child(0).pressed.emit()
	assert(not panel.visible and a.inventory.get_items()[POTION] == potions - 1)
	player.global_position.z = a.global_position.z
	a.interact(player)
	assert(panel.visible and a.searched and panel.left.get_child_count() == 1)
	player.global_position.z += 5.0
	search._process(0.01)
	assert(not panel.visible and not player.controls_locked)
	player.global_position.z = b.global_position.z
	b.interact(player)
	assert(not b.searched and not a.inventory.contents_changed.is_connected(panel.left.refresh))
	panel.get_node("%Close").pressed.emit()
	player.global_position.z = a.global_position.z
	a.interact(player)
	assert(panel.left.get_child_count() == 1 and a.duration == duration)
	panel.get_node("%Close").pressed.emit()
	# 等待时移除目标，验证场景卸载不会残留操作锁。
	player.global_position.z = b.global_position.z
	b.interact(player)
	# 目标离场只应解除搜索持有的凭证。
	var stun := player.request_control(self, [&"move", &"look"])
	b.get_parent().remove_child(b)
	b.free()
	assert(not panel.visible and not player.can_perform(&"look"))
	player.release_control(stun)
	assert(not player.controls_locked and not panel.visible)
	# 仅在自动测试中固定为战斗房 A，确保连续两次换房都有刷新点。
	var rooms: BRoomManager = $RoomSystem
	rooms.room_types[0].rooms = [rooms.first_room]
	# 切换前的背包数量快照。
	var before := player.backpack.inventory.get_items()
	# 从真实钥匙和出口进入新房，确认搜索管理器绑定新容器。
	var room := rooms.get_current_room()
	room.key.interact(player)
	room.exit_door.interact(player)
	assert(rooms.get_current_room() != room and player.backpack.inventory.get_items() == before)
	room = rooms.get_current_room()
	# 新房同名容器必须重新搜索。
	var next_chest: BItemChest = room.get_node("ChestA/Chest")
	player.global_position.z = next_chest.global_position.z
	next_chest.interact(player)
	assert(player.controls_locked and panel.visible and not next_chest.searched)
	# 搜索途中卸载玩法管理器，玩家和背包仍可独立工作。
	search.free()
	assert(not player.controls_locked and not next_chest.can_interact(player))
	assert(player.backpack.try_receive(POTION, 1) == 0)
	player.backpack.max_weight = 100
	assert(player.backpack.try_receive(POTION, 1) == 1)
	before = player.backpack.inventory.get_items()
	room.key.interact(player)
	room.exit_door.interact(player)
	assert(rooms.get_current_room() != room)
	assert(rooms.get_current_room().find_children("*", "BItemChest", true, false).is_empty())
	assert(player.backpack.inventory.get_items() == before)
	# 支持鼠标捕获的窗口环境中，检查卸载系统后可实际步行。
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# 仅比较水平位移，排除重力影响。
		var origin := player.global_position
		Input.action_press("move_forward")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("move_forward")
		assert(Vector2(player.position.x - origin.x, player.position.z - origin.z).length() > 0.001)
		print("WALK PASS")
	else:
		print("WALK SKIPPED: mouse capture unavailable")
	return true


func _check_generation() -> bool:
	# 固定种子使保底和耗时分组可复现。
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	# 模拟只有一个有效点且常规判定失败的房间。
	var room := Node3D.new()
	# 概率为零的禁用点不能参与保底。
	var disabled := BSearchPoint.new()
	disabled.spawn_chance = 0
	room.add_child(disabled)
	# 使用极低概率触发保底，并验证保底仍使用本点类型概率。
	var point := BSearchPoint.new()
	point.spawn_chance = 0.00001
	point.rare_chance = 1.0
	room.add_child(point)
	assert(rng.randf() > point.spawn_chance)
	rng.seed = 2026
	BSearchPoint.populate(room, GameManager.item_database, rng)
	assert(disabled.get_child_count() == 0 and point.get_child_count() == 1)
	assert(point.get_child(0).rare and not point.get_child(0).inventory.get_items().is_empty())
	room.free()

	# 按首房刷新点的高价值概率采样，索引零为短时组，一为长时组。
	var samples := [0, 0]
	# 每组中出现高单价物品的次数。
	var hits := [0, 0]
	for i in 1000:
		# 每次生成全新的容器。
		var chest: BItemChest = preload("res://SearchSystem/search_chest.tscn").instantiate()
		assert(chest.initialize(GameManager.item_database, rng, rng.randf() < 0.25))
		# 重新按单价核对最高价值，忽略堆叠数。
		var value := 0
		for id in chest.inventory.get_items():
			value = maxi(value, GameManager.item_database.get_item(id).base_value)
		assert(chest.search_value == value)
		# 以重叠区间中点划分长短耗时。
		var group := int(chest.duration >= 3.25)
		samples[group] += 1
		if value >= BItemChest.HIGH_PRICE:
			hits[group] += 1
		chest.free()
	print("SEARCH short %d/%d long %d/%d" % [hits[0], samples[0], hits[1], samples[1]])
	assert(hits[1] * samples[0] > hits[0] * samples[1])
	return true


func _set_ctrl(pressed: bool) -> void:
	# 模拟按下和松开 Ctrl，确保列表点击读取实际输入状态。
	var event := InputEventKey.new()
	event.keycode = KEY_CTRL
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
