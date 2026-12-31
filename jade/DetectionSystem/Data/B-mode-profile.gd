# 脚本中文名：盒子模式配置
# 脚本类型：Data
# 脚本作用：定义模式名和启用集合，供多个组件只读复用。
# 创建者：Maluxiye

class_name BModeProfile
extends Resource

## 组件内唯一的模式标识。
@export var mode_id: StringName
## 进入模式时基础开关为开的盒子 ID，其余默认关闭。
@export var enabled_ids: Array[StringName] = []


func includes(id: StringName) -> bool:
	return id in enabled_ids
