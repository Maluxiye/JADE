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
		if not OS.is_debug_build() or not _check_database() or not _check_inventory() or not _check_panel():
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
	# 验证场景中放置两个宝箱的房间。
	var room := $RoomContainer.get_child(0)
	# 第一个测试宝箱，用于验证物品存取。
	var a: BItemChest = room.get_node("ChestA")
	# 第二个测试宝箱，用于检查两个宝箱的库存是否独立。
	var b: BItemChest = room.get_node("ChestB")
	# 用于检查双栏列表和存取操作的玩家面板。
	var panel := player.item_panel
	player.global_position.z = a.global_position.z
	$InteractionSystem.try_interact(player, player.get_node("Camera3D"))
	assert(panel.visible and panel.amount.value == 1 and a.inventory != null)
	panel.amount.value = 2
	panel.left.get_child(0).pressed.emit()
	assert(panel.left.get_child_count() == 0 and player.backpack.get_items()[POTION] == 5)
	for i in 2:
		panel.close()
		a.interact(player)
		assert(a.inventory.get_items().is_empty())
	panel.right.get_child(0).pressed.emit()
	panel.amount.value = 2
	panel.left.get_child(0).pressed.emit()
	assert(a.inventory.get_items()[POTION] == 1 and player.backpack.get_items()[POTION] == 4)
	for i in 3:
		b.interact(player)
	assert(not a.inventory.contents_changed.is_connected(panel.left.refresh))
	a.inventory.add_item(POTION, 1)
	assert(b.inventory.get_items()[POTION] == 7)
	for row in panel.left.get_children():
		if row.text.contains("小型治疗药水"):
			row.pressed.emit()
			break
	assert(b.inventory.get_items()[POTION] == 6 and player.backpack.get_items()[POTION] == 5)
	panel.close()
	return true
