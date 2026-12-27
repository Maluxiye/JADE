# 脚本中文名：物品定义
# 脚本类型：Data
# 脚本作用：保存物品表中一行的共享属性。
# 创建者：Maluxiye

class_name BItemData
extends RefCounted

## 物品的唯一标识，供库存和数据库查询，保留前导零。
var item_id: StringName
## 物品列表中显示的名称。
var item_name: String
## 物品所属类别，如材料或消耗品。
var category: StringName
## 物品的稀有度标记。
var rarity: StringName
## 单件物品的基础价值，表中留空时为零。
var base_value: int
## 物品图标的资源路径，无效时使用默认图标。
var icon_path: String
## 物品的详细说明文本。
var description: String
## 单件负重，单位为千克。
var weight := 1
## 普通容器抽取权重，零表示不掉落。
var normal_weight := 1
## 高价值容器抽取权重，零表示不掉落。
var rare_weight := 1
