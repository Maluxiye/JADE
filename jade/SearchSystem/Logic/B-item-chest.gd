# 脚本中文名：物品宝箱
# 脚本类型：Logic
# 脚本作用：生成并保留独立物资、搜索耗时与完成状态，响应玩家交互。
# 创建者：Maluxiye

class_name BItemChest
extends BGameInteractable

## 高价物品的最低单价。
const HIGH_PRICE := 40
## 普通价格段等待秒数范围。
const SHORT_TIME := Vector2(1.5, 3.5)
## 高价格段等待秒数范围。
const LONG_TIME := Vector2(3, 6)
## 每次抽取的最大件数，重复抽取会合并。
const MAX_STACK := 3
## 当前容器的剩余物资。
var inventory: BInventory
## 是否使用高价值外观及权重。
var rare := false
## 初始物资的最高单件价格。
var search_value := 0
## 初始化时抽取的总耗时，单位为秒。
var duration := 0.0
## 完成等待后永久置为真，与库存是否为空无关。
var searched := false


func initialize(db: BItemDatabase, rng: RandomNumberGenerator, high: bool) -> bool:
	rare = high
	inventory = BInventory.new(db)
	# 物品编号与抽样权重按相同顺序排列。
	var ids := db.get_ids()
	# 当前容器使用的相对权重。
	var weights := PackedFloat32Array()
	# 排除空表和全零权重。
	var available := false
	for id in ids:
		# 共享物品配置。
		var item := db.get_item(id)
		weights.append(item.rare_weight if rare else item.normal_weight)
		available = available or weights[-1] > 0
	if not available:
		return false
	for i in rng.randi_range(1, 2):
		# 本轮抽中的物品编号。
		var id := ids[rng.rand_weighted(weights)]
		if inventory.add_item(id, rng.randi_range(1, MAX_STACK)) == 0:
			return false
		search_value = maxi(search_value, db.get_item(id).base_value)
	# 单价决定分段，数量和容器类型均不参与。
	var limits := LONG_TIME if search_value >= HIGH_PRICE else SHORT_TIME
	duration = rng.randf_range(limits.x, limits.y)
	interaction_prompt = "高价值宝箱" if rare else "普通宝箱"
	$GoldBand.visible = rare
	return true


func _ready() -> void:
	interacted.connect(_open)


func get_prompt(_player: BPlayer) -> String:
	return ("打开" if searched else "搜索") + interaction_prompt


func _open(player: BPlayer) -> void:
	if inventory != null and not player.item_panel.visible:
		player.item_panel.open(self, player)
