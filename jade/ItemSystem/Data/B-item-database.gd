# 脚本中文名：物品数据库
# 脚本类型：Data
# 脚本作用：校验并加载物品表，提供定义和图标查询。
# 创建者：Maluxiye

class_name BItemDatabase
extends RefCounted

## 物品表必须包含且只能出现一次的列名。
const COLUMNS := ["item_id", "item_name", "category", "rarity", "base_value", "icon_path", "description"]
## 物品图标无法加载时使用的备用资源路径。
const DEFAULT_ICON := "res://ItemSystem/Data/default.svg"

## 按物品 ID 索引已通过校验的物品定义。
var _items: Dictionary[StringName, BItemData] = {}
## 按物品 ID 缓存已加载的图标，重新载入成功后清空。
var _icons: Dictionary[StringName, Texture2D] = {}
## 最近一次加载失败的详细原因，每次开始加载时清空。
var last_error := ""


func load_csv(path: String = "res://ItemSystem/Data/item.csv") -> bool:
	last_error = ""
	# 读取物品表的文件句柄。
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail(path, 1, "", "文件不可读 %s" % FileAccess.get_open_error())
	# 表头列名，用于按列名定位每个字段。
	var header := file.get_csv_line()
	for i in header.size():
		header[i] = header[i].trim_prefix("\uFEFF").strip_edges()
	for field in COLUMNS:
		if header.count(field) != 1:
			return _fail(path, 1, "", "缺少或重复列 " + field)

	# 暂存已通过校验的物品，整张表校验成功后再替换现有数据。
	var pending: Dictionary[StringName, BItemData] = {}
	# 当前 CSV 记录序号，表头计为第一条，供报错定位。
	var line := 1
	while file.get_position() < file.get_length():
		line += 1
		# 当前记录的原始字段列表。
		var row := file.get_csv_line()
		if row.size() == 1 and row[0].strip_edges().is_empty():
			continue
		# 报错时标识当前物品，缺少该列时留空。
		var id := row[header.find("item_id")] if header.find("item_id") < row.size() else ""
		if row.size() != header.size():
			return _fail(path, line, id, "列数应为 %d，实际 %d" % [header.size(), row.size()])
		# 按表头列名保存去除首尾空白后的字段值。
		var fields := {}
		for i in header.size():
			fields[header[i]] = row[i].strip_edges()
		# 当前记录解析出的物品定义，基础价值无效时为空。
		var data := _parse_row(fields)
		if data == null:
			return _fail(path, line, id, "价格、重量和抽取权重须为非负整数")
		# 当前物品的校验错误信息，空字符串表示通过。
		var error := _validate_item(data, pending)
		if error != "":
			return _fail(path, line, id, error)
		pending[data.item_id] = data
	_items = pending
	_icons.clear()
	return true


func _fail(path: String, line: int, id: String, reason: String) -> bool:
	last_error = "%s:%d [item_id=%s] %s" % [path, line, id, reason]
	push_error(last_error)
	return false


func _parse_row(fields: Dictionary) -> BItemData:
	# 转换为整数前的基础价值文本。
	var price: String = fields.base_value
	if price != "":
		if not price.is_valid_int() or price.begins_with("-") or price.begins_with("+"):
			return null
		# 去掉前导零的数字串，用于判断是否超出有符号 64 位整数范围。
		var digits := price.lstrip("0")
		if digits.length() > 19 or (digits.length() == 19 and digits > "9223372036854775807"):
			return null
	# 用于保存本行各字段的新物品定义。
	var data := BItemData.new()
	data.item_id = fields.item_id
	data.item_name = fields.item_name
	data.category = fields.category
	data.rarity = fields.rarity
	data.base_value = price.to_int()
	data.icon_path = fields.icon_path
	data.description = fields.description
	for field in ["weight", "normal_weight", "rare_weight"]:
		# 兼容缺少新列的旧物品表，默认值为一。
		var value: String = fields.get(field, "1")
		if not value.is_valid_int() or value.begins_with("-") or value.length() > 9:
			return null
		data.set(field, value.to_int())
	return data


func _validate_item(data: BItemData, pending: Dictionary) -> String:
	if data.item_id == &"" or pending.has(data.item_id):
		return "item_id 为空或重复"
	if data.item_name.is_empty():
		return "item_name 为空"
	if data.category == &"":
		return "category 为空"
	return ""


func get_ids() -> Array[StringName]:
	return _items.keys()


func get_item(id: StringName) -> BItemData:
	return _items.get(id)


func has_item(id: StringName) -> bool:
	return _items.has(id)


func get_icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		# 用于查询图标路径的物品定义。
		var data := get_item(id)
		# 待检查的图标资源路径，查不到物品时留空。
		var path := data.icon_path if data else ""
		# 最终写入缓存的图标纹理，加载失败时改用默认图标。
		var icon: Texture2D
		if path.begins_with("res://") and ResourceLoader.exists(path, "Texture2D"):
			icon = load(path) as Texture2D
		if icon == null:
			push_warning("物品 %s 的 icon_path 无效，使用默认图标：%s" % [id, path])
			icon = load(DEFAULT_ICON) as Texture2D
		_icons[id] = icon
	return _icons[id]
