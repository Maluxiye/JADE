# 脚本中文名：玩家移动状态
# 脚本类型：Logic
# 脚本作用：配置当前状态的主动速度并按实际步距计算镜头起伏。
# 创建者：Maluxiye

class_name BMovementState
extends BState

## 主动水平速度，单位为米每秒，待机时为零。
@export_range(0.0, 20.0, 0.1, "or_greater") var speed := 0.0
## 镜头上下起伏的最大幅度，单位为米，设为零关闭。
@export_range(0.0, 0.1, 0.001) var bob_height := 0.0
## 镜头完成一次起伏的行进距离，单位为米。
@export_range(0.1, 5.0, 0.1, "or_greater") var bob_distance := 1.6


func bob_offset(distance: float) -> float:
	return sin(distance * TAU / bob_distance) * bob_height
