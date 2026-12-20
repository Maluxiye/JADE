# 脚本中文名：房间类型配置
# 脚本类型：Data
# 脚本作用：保存一个房间类型的抽取权重和可用地形清单。
# 创建者：Maluxiye

class_name BRoomTypeData
extends Resource

@export var room_type: BRoomData.RoomType = BRoomData.RoomType.COMBAT
@export_range(0.0, 100.0, 0.1, "or_greater") var weight: float = 1.0
@export var rooms: Array[BRoomData] = []
