# 脚本中文名：房间实例
# 脚本类型：Logic
# 脚本作用：校验手动摆放的房间组件并管理本次访问中的钥匙、出口锁与交互提示。
# 创建者：Maluxiye

class_name BRoom
extends Node3D

## 玩家进入房间时使用的出生位置和朝向。
@export var player_spawn: Marker3D
## 玩家拾取后可解锁出口的钥匙交互点。
@export var key: BGameInteractable
## 触发前往下一间房间的出口交互点。
@export var exit_door: BGameInteractable
## 触发本局撤离的交互点。
@export var extraction_point: BGameInteractable

## 记录本次进入房间后是否已拾取钥匙。
var _has_key := false


func _ready() -> void:
	BSearchPoint.populate(self, GameManager.item_database, RandomNumberGenerator.new())


## 按房间类型检查出生点和交互组件，返回首个配置错误，校验通过时返回空字符串。
func get_setup_error(room_type: BRoomData.RoomType) -> String:
	if not is_instance_valid(player_spawn) or not is_ancestor_of(player_spawn):
		return "缺少房间内的出生点。"
	if not _has_component(key):
		return "缺少房间内的钥匙。"
	if not _has_component(exit_door):
		return "缺少房间内的出口门。"
	if key == exit_door or extraction_point == key or extraction_point == exit_door:
		return "钥匙、出口门和撤离点必须分别绑定不同的交互点。"
	if room_type == BRoomData.RoomType.EXTRACTION or extraction_point != null:
		if not _has_component(extraction_point):
			return "缺少房间内的撤离点。"
		if room_type != BRoomData.RoomType.EXTRACTION:
			return "只有撤离房可以绑定撤离点。"
	return ""


## 开始一次新的房间访问，清除钥匙拾取状态并重新显示钥匙。
func reset_visit() -> void:
	_has_key = false
	key.show()
	key.interaction_prompt = "拾取钥匙"
	exit_door.interaction_prompt = "需要本房钥匙"
	if extraction_point != null:
		extraction_point.interaction_prompt = "撤离并结束本局"


## 首次拾取本房钥匙时隐藏钥匙并解锁出口，重复拾取时返回失败。
func pick_up_key() -> bool:
	if _has_key:
		return false
	_has_key = true
	key.hide()
	exit_door.interaction_prompt = "继续探索"
	return true


## 根据本次访问是否已拾取钥匙判断出口是否解锁。
func is_exit_unlocked() -> bool:
	return _has_key


func _has_component(target: BGameInteractable) -> bool:
	return is_instance_valid(target) and is_ancestor_of(target)
