# 脚本中文名：移动结果
# 脚本类型：Data
# 脚本作用：保存物理移动后的位移、有效步距和着地状态。
# 创建者：Maluxiye

class_name BMotionResult
extends RefCounted

## 碰撞后的水平位移，单位为米。
var horizontal_delta := Vector3.ZERO
## 主动地面移动的步距，单位为米。
var ground_distance := 0.0
## 本帧结束时是否在地面。
var grounded := false
## 是否刚从空中落地。
var landed := false
## 本帧结束时的世界位置，单位为米。
var position := Vector3.ZERO
