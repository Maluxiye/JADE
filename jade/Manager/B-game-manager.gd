# 脚本中文名：游戏管理器
# 脚本类型：Manager
# 脚本作用：协调全局游戏流程和跨场景生命周期。
# 创建者：Maluxiye

class_name BGameManager
extends Node

## 供背包、宝箱和界面共用的全局物品数据库。
var item_database := BItemDatabase.new()
## 标记物品表是否已成功加载。
var items_ready := false


func _ready() -> void:
	items_ready = item_database.load_csv()
