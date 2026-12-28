# 脚本中文名：操作限制凭证
# 脚本类型：Data
# 脚本作用：记录一次操作限制的来源、禁用项和鼠标请求。
# 创建者：Maluxiye

class_name BControlToken
extends RefCounted

## 在当前玩家控制组件内唯一的申请编号。
var id: int
## 离场时自动撤销限制的申请方。
var source: Node
## 本次禁止的动作名集合。
var actions: Array[StringName]
## 是否要求显示鼠标。
var show_cursor: bool
