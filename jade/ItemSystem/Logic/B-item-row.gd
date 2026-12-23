# 脚本中文名：物品列表行
# 脚本类型：Logic
# 脚本作用：显示图标、名称与数量并上报点击的物品 ID。
# 创建者：Maluxiye

class_name BItemRow
extends Button

signal clicked(id: StringName)

## 点击此行时上报的物品 ID。
var _item_id: StringName


func display(data: BItemData, count: int, texture: Texture2D) -> void:
	_item_id = data.item_id
	icon = texture
	text = "  %s     × %d" % [data.item_name, count]
	tooltip_text = ("%s  %s\n%s" % [data.category, data.rarity, data.description]).strip_edges()
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.y = 56
	add_theme_constant_override("icon_max_width", 40)
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)


func _on_pressed() -> void:
	clicked.emit(_item_id)
