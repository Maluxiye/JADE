# 脚本中文名：影子怪物移动
# 脚本类型：Logic
# 脚本作用：沿导航路径巡逻、追向记忆坐标或加速回到刷新点。
# 创建者：Maluxiye

class_name BShadowMovement
extends NavigationAgent3D

## 巡逻沿出生朝向往返的最大半径（米），0 表示原地待命。
@export_range(0.0, 10.0, 0.1) var patrol_radius := 1.5
## 巡逻速度（米每秒）。
@export_range(0.1, 5.0, 0.1) var patrol_speed := 1.0
## 追击速度（米每秒），不受巡逻边界限制。
@export_range(0.1, 10.0, 0.1) var chase_speed := 3.5
## 返回速度（米每秒），穿过巡逻边界后依然保持。
@export_range(0.1, 10.0, 0.1) var return_speed := 3.0
## 出生时的脚底坐标，返回时以此为终点。
var spawn: Vector3
## 上次提交的世界目标，初始无穷大确保原点也能触发首次寻路。
var _goal := Vector3.INF
## 上帧实际走过的水平速度（米每秒），停下等候时为零。
var speed := 0.0
## 执行物理碰撞与转向的角色。
@onready var _body: CharacterBody3D = get_parent()


func _ready() -> void:
	spawn = _body.global_position


func at_home() -> bool:
	return reached(spawn)


func reached(point: Vector3) -> bool:
	return _body.global_position.distance_to(point) <= path_desired_distance


func go_to(goal: Vector3, limit: float, dt: float) -> void:
	if NavigationServer3D.map_get_iteration_id(get_navigation_map()) == 0:
		stop()
		return
	if _goal.distance_to(goal) > 0.025:
		_goal = goal
		target_position = _reachable_goal(goal)
	# 导航终点可能在木桶内，此时停在最后可达位置。
	var offset := get_next_path_position() - _body.global_position
	offset.y = 0.0
	if is_navigation_finished() or offset.length() < 0.001:
		stop()
		return
	_body.look_at(_body.global_position + offset)
	_body.velocity = offset.normalized() * minf(limit, offset.length() / dt)
	_body.move_and_slide()
	speed = _body.get_position_delta().length() / dt


func _reachable_goal(goal: Vector3) -> Vector3:
	# 桶内线索位于不可走区域。优先找靠近来路的一侧，避免绕去桶背面。
	var closest := NavigationServer3D.map_get_closest_point(get_navigation_map(), goal)
	if closest.distance_to(goal) > radius:
		closest = NavigationServer3D.map_get_closest_point(
			get_navigation_map(), goal.move_toward(_body.global_position, radius * 2.0)
		)
	closest.y = goal.y
	return closest


func stop() -> void:
	_body.velocity = Vector3.ZERO
	speed = 0.0
