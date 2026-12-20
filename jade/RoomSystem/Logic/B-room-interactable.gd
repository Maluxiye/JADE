# 脚本中文名：房间交互点
# 脚本类型：Logic
# 脚本作用：定义手动摆放的钥匙、出口门和撤离点的交互位置与距离。
# 创建者：Maluxiye

class_name BRoomInteractable
extends Marker3D

enum Action { PICKUP, OPEN_DOOR, EXTRACT }

@export var action: Action = Action.PICKUP
@export_range(0.1, 20.0, 0.1, "or_greater") var interaction_distance: float = 2.0
