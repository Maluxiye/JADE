# 脚本中文名：房间地形配置
# 脚本类型：Data
# 脚本作用：保存单个房间地形的唯一标识、类型和场景引用。
# 创建者：Maluxiye

class_name BRoomData
extends Resource

enum RoomType { COMBAT, TRADE, EXTRACTION }

@export var room_id: StringName
@export var room_type: RoomType = RoomType.COMBAT
@export var scene: PackedScene
