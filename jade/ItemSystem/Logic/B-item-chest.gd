# 脚本中文名：物品宝箱
# 脚本类型：Logic
# 脚本作用：在首次交互时初始化独立库存并打开玩家的物品面板。
# 创建者：Maluxiye

class_name BItemChest
extends BGameInteractable

## 首次打开宝箱时按物品 ID 配置的初始数量。
@export var initial_items: Dictionary[StringName, int] = {}
## 此宝箱独立持有的库存，首次打开时初始化。
var inventory: BInventory


func _ready() -> void:
	interacted.connect(_open)


func _open(player: BPlayer) -> void:
	if not GameManager.items_ready:
		return
	if inventory == null:
		# 用于校验并装入初始物品的临时库存。
		var stock := BInventory.new(GameManager.item_database)
		if not stock.add_batch(initial_items):
			push_error("%s 初始物品 ID 或数量无效" % get_path())
			return
		inventory = stock
	player.item_panel.open(self, player.backpack)
