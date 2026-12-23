# 脚本中文名：房间类型配置
# 脚本类型：Data
# 脚本作用：保存一个房间类型的抽取权重和可用地形清单。
# 创建者：Maluxiye

class_name BRoomTypeData
extends Resource

## 此清单对应的房间类型。
@export var room_type: BRoomData.RoomType = BRoomData.RoomType.COMBAT
## 抽取该类型的相对权重，设为零时不参与随机抽取。
@export_range(0.0, 100.0, 0.1, "or_greater") var weight: float = 1.0
## 抽中此类型后供等概率选择的地形清单。
@export var rooms: Array[BRoomData] = []
