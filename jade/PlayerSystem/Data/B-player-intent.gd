# 脚本中文名：单帧操作意图
# 脚本类型：Data
# 脚本作用：记录一次物理帧的持续按键和未被界面消费的操作。
# 创建者：Maluxiye

class_name BPlayerIntent
extends RefCounted

## 横向和纵向移动输入，长度不超过一。
var direction := Vector2.ZERO
## 是否按住奔跑键。
var run_held := false
## 水平和垂直视角增量，单位为弧度。
var look_delta := Vector2.ZERO
## 是否请求普通交互。
var interact_pressed := false
## 是否按住屏息键。
var breath_held := false
## 是否请求离开隐藏点。
var exit_hiding := false
