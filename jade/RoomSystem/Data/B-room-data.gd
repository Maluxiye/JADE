# 脚本中文名：房间地形配置
# 脚本类型：Data
# 脚本作用：保存单个房间地形的唯一标识、类型和场景引用。
# 创建者：Maluxiye

class_name BRoomData
extends Resource

## 区分战斗、交易和撤离房间，用于分类抽取和组件校验。
enum RoomType { COMBAT, TRADE, EXTRACTION }

## 房间地形的唯一标识，用于检查重复配置。
@export var room_id: StringName
## 此地形所属的房间类型。
@export var room_type: RoomType = RoomType.COMBAT
## 进入此房间时要实例化的场景资源。
@export var scene: PackedScene
