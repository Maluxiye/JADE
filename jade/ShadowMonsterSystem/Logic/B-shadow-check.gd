# 脚本中文名：影子怪物验收场景
# 脚本类型：Logic
# 脚本作用：组装白盒导航与红色胶囊，提供木桶起测和逐通道读数。
# 创建者：Maluxiye

class_name BShadowCheck
extends Node

## 复用的影子怪物场景，每次测试生成独立实例。
const MONSTER := preload("res://ShadowMonsterSystem/shadow_monster.tscn")
## 与白盒木桶在同一直线上的巡逻中心，相距 9.3 米。
const HOME := Vector3(-6.65, 0.0, -2.2)
## 依照状态枚举显示的行为名称。
const STATES := ["巡逻", "返回", "气息追踪", "视觉追踪", "攻击"]
## 由宿主提供的当前白盒房间。
var room: BRoom
## 白盒房间内的玩家。
var player: BPlayer
## 当前唯一显示读数的影子怪物。
var monster: BShadowMonster
## 同一间房的测试怪物共享的导航区域。
var _region: NavigationRegion3D
## 当前实例实际命中的次数。
var _hits := 0
## 最近一次出手结果。
var _result := "未出手"


func start(current: BRoom, actor: BPlayer) -> void:
	room = current
	player = actor
	if not is_instance_valid(_region) or not room.is_ancestor_of(_region):
		_build_navigation()
	_restart()


func stop() -> void:
	if is_instance_valid(monster):
		monster.free()
	if is_instance_valid(_region):
		_region.free()


func _build_navigation() -> void:
	# 房间生成宝箱与隐藏点后，用静态碰撞体一次性烘焙通路。
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.1
	mesh.cell_height = 0.05
	mesh.agent_height = 1.8
	mesh.agent_radius = 0.4
	mesh.agent_max_climb = 0.1
	mesh.edge_max_error = 0.5
	# 只解析当前房间，避开动态角色与测试标牌。
	var geometry := NavigationMeshSourceGeometryData3D.new()
	# 白盒地形和隐藏点都是箱体。直接读尺寸，避免运行时回读显卡中的 CSG 网格。
	for block: CSGBox3D in room.find_children("*", "CSGBox3D", true, false):
		if block.use_collision:
			_add_box(geometry, block, block.size)
	for collider: CollisionShape3D in room.find_children("*", "CollisionShape3D", true, false):
		if collider.get_parent() is StaticBody3D and collider.shape is BoxShape3D and not collider.disabled:
			_add_box(geometry, collider, collider.shape.size)
	NavigationServer3D.bake_from_source_geometry_data(mesh, geometry)
	_region = NavigationRegion3D.new()
	_region.navigation_mesh = mesh
	room.add_child(_region)


func _add_box(geometry: NavigationMeshSourceGeometryData3D, node: Node3D, size: Vector3) -> void:
	# 将静态箱体三角面转换到房间的局部坐标系。
	var box := BoxMesh.new()
	box.size = size
	geometry.add_faces(box.get_faces(), room.global_transform.affine_inverse() * node.global_transform)


func _restart() -> void:
	if is_instance_valid(monster):
		monster.free()
	_hits = 0
	_result = "未出手"
	monster = spawn(HOME)
	monster.machine.attack.resolved.connect(_record_attack)


func spawn(point: Vector3) -> BShadowMonster:
	# 在进树前设置刷新点，确保返程目标与实际摆放一致。
	var instance: BShadowMonster = MONSTER.instantiate()
	instance.position = point
	room.add_child(instance)
	instance.bind_target(player)
	return instance


func start_barrel() -> void:
	if not is_instance_valid(monster) or not is_instance_valid(player) or player.control.cursor_requested:
		return
	# 用真实交互入口从桶的西侧进入，退出时面向靠近的怪物。
	var spot: BHidingSpot = room.get_node("HidingSpot_Barrel")
	_restart()
	# 出桶时正对靠桶等候的怪物，侧向错开交互射线。
	var outside := spot.anchor.global_position + Vector3(-1.8, 0.0, 0.8)
	player.teleport_to(Transform3D(Basis.looking_at(Vector3(0.7, 0, -0.8)), outside))
	player.interaction_manager.try_interact(player, player.get_interaction_origin())
	monster.global_position = spot.anchor.global_position + Vector3.LEFT * 5.0


func _record_attack(hit: bool) -> void:
	if hit:
		_hits += 1
	_result = "命中" if hit else "扑空"


func readout() -> String:
	if not is_instance_valid(monster) or not is_instance_valid(player):
		return ""
	# 起手和出手分开显示，方便测试入桶、后退与连续扣血。
	var machine := monster.machine
	# 当前行动及其攻击阶段。
	var action: String = STATES[machine.state]
	if machine.state == BShadowStateMachine.State.ATTACK:
		action = "前摇" if machine.attack.phase == BShadowAttack.Phase.WINDUP else "收招"
	return "影子 · %s　%.1f 米/秒　间距 %.2f 米　生命 %d\n视觉  %s\n气息  %s\n上次%s　命中 %d 次　T 切换红球　R 桶内起测\nE 进出　Q 按住屏息　Shift 奔跑" % [
		action, monster.movement.speed, monster.global_position.distance_to(player.global_position),
		player.health, _clue(machine.visual), _clue(machine.breath), _result, _hits
	]


func _clue(record: BShadowClue) -> String:
	if not record.is_valid(monster.now_ms):
		return "无"
	# 以最后采样时刻区分本帧确认与只剩记忆，坐标为地面 X、Z。
	var age := monster.now_ms - record.confirmed_ms
	return "%s　(%.2f, %.2f)" % [
		"当前" if age == 0 else "记忆剩 %.1f 秒" % (ceilf((record.lifetime_ms - age) / 100.0) / 10.0),
		record.position.x, record.position.z
	]
