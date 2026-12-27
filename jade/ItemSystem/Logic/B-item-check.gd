# 脚本中文名：物品系统验证
# 脚本类型：Logic
# 脚本作用：提供双宝箱验证场景并检查配置和库存交互。
# 创建者：Maluxiye

class_name BItemCheck
extends Node

## 库存和面板测试使用的药水 ID。
const POTION := &"10001"
## 验证场景中持有背包和物品面板的玩家。
@onready var player: BPlayer = $Player
## 分别统计两个测试库存发出的内容变更信号次数。
var changes := [0, 0]


func _ready() -> void:
	player.backpack.add_item(POTION, 3)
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
	# 使用玩家持有的真实面板。
	var panel := player.item_panel
	assert(not a.rare and b.rare and a.inventory != b.inventory)
	# 中断前的初始库存。
	var original := a.inventory.get_items()
	# 中断前的总耗时，单位为秒。
	var duration := a.duration
	assert(not original.is_empty() and not b.inventory.get_items().is_empty())
	player.global_position.z = a.global_position.z
	$InteractionSystem.try_interact(player, player.get_node("Camera3D"))
	assert(panel.visible and not a.searched and panel.left.get_child_count() == 0)
	panel._process(duration * 0.6)
	panel.close()
	assert(not panel.visible and not a.searched)
	a.interact(player)
	panel._process(duration * 0.6)
	assert(not a.searched and a.duration == duration and a.inventory.get_items() == original)
	player.set_monster_locked(true)
	await get_tree().create_timer(duration * 0.4 + 0.1).timeout
	assert(a.searched and panel.left.get_child_count() == original.size())
	assert(player.get_node("DangerHUD/Warning").is_visible_in_tree())
	player.set_monster_locked(false)
	panel.close()
	a.interact(player)
	assert(panel.left.get_child_count() == original.size())
	player.max_weight = 0
	panel.left.get_child(0).pressed.emit()
	assert(a.inventory.get_items() == original and player.backpack.total_weight() == 3)
	assert(panel.status.text.contains("负重不足"))
	player.max_weight = 100
	# 操作前双方总重量，单位为千克。
	var total := a.inventory.total_weight() + player.backpack.total_weight()
	_set_ctrl(true)
	for i in original.size():
		panel.left.get_child(0).pressed.emit()
	_set_ctrl(false)
	assert(a.inventory.get_items().is_empty() and player.backpack.total_weight() == total)
	panel.close()
	a.interact(player)
	assert(panel.left.get_child_count() == 0 and panel.right.get_child_count() > 0)
	# 背包首行为初始药水，验证单件和整组存入。
	var potions: int = player.backpack.get_items()[POTION]
	panel.right.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == 1 and player.backpack.get_items()[POTION] == potions - 1)
	_set_ctrl(true)
	panel.right.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == potions and not player.backpack.get_items().has(POTION))
	player.max_weight = player.backpack.total_weight() + 1
	panel.left.get_child(0).pressed.emit()
	assert(panel.status.text.contains("负重不足") and a.inventory.get_items()[POTION] == potions)
	_set_ctrl(false)
	panel.left.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == potions - 1 and player.backpack.get_items()[POTION] == 1)
	assert(a.inventory.total_weight() + player.backpack.total_weight() == total)
	panel.close()
	b.interact(player)
	assert(not b.searched and not a.inventory.contents_changed.is_connected(panel.left.refresh))
	panel.close()
	a.interact(player)
	assert(panel.left.get_child_count() == 1 and a.duration == duration)
	panel.close()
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
