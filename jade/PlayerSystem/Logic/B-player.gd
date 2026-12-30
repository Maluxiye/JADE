# 脚本中文名：第一人称玩家
# 脚本类型：Logic
# 脚本作用：协调玩家输入、权限、移动、视角、受击扣血、场景交互和换房重置。
# 创建者：Maluxiye

class_name BPlayer
extends CharacterBody3D

## 目标变化时报告提示文字，空串表示隐藏。
signal prompt_changed(message: String)
## 收到房间消息时通知可选界面。
signal feedback_requested(message: String)
## 请求打开随身背包，未组装独立面板时不显示入口。
signal backpack_requested
## 通过背包库存和当前操作检查后提交物品编号，实际效果由物品处理者执行。
signal item_use_requested(item_id: StringName)

## 生命值实际变化后报告剩余值和上限。
signal health_changed(current: int, maximum: int)

## 按移动状态枚举顺序映射视觉姿态。
const POSTURES := [&"idle", &"walk", &"run"]

## 开局生命上限，换房保留当前生命。
@export_range(1, 10000) var max_health := 100
## 当前生命，归零后保留操作权，等待后续死亡规则。
@onready var health := max_health
## 攻击判定使用的独立受击区域。
@onready var hurt_box: Area3D = $HurtBox
## 可选的场景交互服务。
@export var interaction_manager: BInteractionManager
## 可选的房间通知来源。
@export var room_manager: BRoomManager
## 是否允许按住奔跑键进入奔跑模式。
@export var run_enabled := true
## 开启后超过负重上限时只能步行。
@export var overweight_blocks_run := false
## 兼容旧接口的操作限制汇总，业务判断使用 can_perform。
var controls_locked: bool:
	get:
		return is_instance_valid(control) and control.has_restrictions()
## 当前占用的隐藏点，未躲藏时为空。
var hiding_spot: BHidingSpot
## 进入前的站位和朝向，用于所有类型的退出。
var _outside_transform: Transform3D
## 进入前的俯仰角，单位为弧度。
var _outside_pitch := 0.0
## 躲藏时的基准水平朝向，单位为弧度。
var _hiding_yaw := 0.0
## 相对基准的水平和俯仰角，单位为弧度。
var _hiding_angles := Vector2.ZERO
## 上次发给界面的提示，用于避免重复通知。
var _prompt := ""
## 兼容旧版总锁调用的独立凭证。
var _legacy: BControlToken
## 屏息只持有本次气息抑制，不影响隐藏点或其他来源。
var _breath_token: BSuppressionToken
## 可选的感知判定组件。
@onready var detection: BDetectionComponent = get_node_or_null("DetectionComponent")
## 换房保留的玩家背包。
@onready var backpack: BPlayerBackpack = $Backpack
## 采集持续按键并缓存未消费的单次操作。
@onready var input_source: BPlayerInput = $Input
## 合并各来源的操作限制并管理鼠标模式。
@onready var control: BPlayerControl = $Control
## 按方向和奔跑资格决定待机、行走或奔跑。
@onready var state_machine: BMovementStateMachine = $MovementStateMachine
## 统一执行主动移动、推力和重力并测量有效步距。
@onready var movement: BMovement = $Movement
## 根据有效步距和着地变化报告脚步与落地。
@onready var footsteps: BFootsteps = $Footsteps
## 控制俯仰和镜头起伏，提供独立的稳定交互视点。
@onready var camera_rig: BCameraRig = $CameraRig
## 冲刺消耗的体力，换房时保留。
@onready var stamina: BPlayerReserve = $Stamina
## 屏息消耗的肺活量，换房时保留。
@onready var lung_capacity: BPlayerReserve = $LungCapacity
## 独立记录屏息状态并通知监听者。
@onready var breath: BBreathHold = $BreathHold
## 按怪物实例追踪锁定并在来源离场时自动清理。
@onready var threats: BThreatTracker = $ThreatTracker
## 显示体力、肺活量、交互提示、房间反馈与危险警告。
@onready var hud: BPlayerHud = get_node_or_null("PlayerHUD")


func _ready() -> void:
	if is_instance_valid(detection):
		footsteps.stepped.connect(detection.sound.try_emit)
		footsteps.landed.connect(detection.sound.try_emit)
		breath.holding_changed.connect(_on_holding_changed)
		if is_instance_valid(detection.light):
			detection.light.lantern = get_view_camera().get_node_or_null("CrystalLantern/JadeLight")
		_on_holding_changed(breath.holding)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(hud):
		health_changed.connect(hud.show_health)
		hud.show_health(health, max_health)
		prompt_changed.connect(hud.show_prompt)
		feedback_requested.connect(hud.show_feedback)
		threats.danger_changed.connect(hud.show_danger)
		hud.show_danger(threats.is_threatened())
	if is_instance_valid(room_manager):
		room_manager.feedback_requested.connect(feedback_requested.emit)
		room_manager.room_changed.connect(_on_room_changed)


func _on_holding_changed(holding: bool) -> void:
	if not is_instance_valid(detection):
		return
	if holding and _breath_token == null:
		_breath_token = detection.suppress_channels(breath, [&"breath"])
	elif not holding:
		detection.release(_breath_token)
		_breath_token = null


func _unhandled_input(event: InputEvent) -> void:
	if control.cursor_requested:
		return
	if event.is_action_pressed("backpack") and can_perform(&"backpack") and backpack_requested.has_connections():
		get_viewport().set_input_as_handled()
		backpack_requested.emit()
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		input_source.clear_transient()
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		input_source.collect(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	# 只处理本帧允许的主动操作，退出隐藏点独立于普通交互。
	var intent := control.filter_intent(input_source.sample())
	if hiding_spot != null and intent.exit_hiding:
		exit_hiding()
		intent.interact_pressed = false
	# 本帧的移动模式同时决定速度、视觉姿态与镜头表现。
	var mode := update_abilities(intent, delta)
	if hiding_spot != null:
		# 固定藏身位置，仍按玩家规则更新屏息、体力和观察。
		if not camera_rig.transitioning():
			_hiding_angles = control.hiding_rules.clamp_view(_hiding_angles + intent.look_delta)
		rotation.y = _hiding_yaw + _hiding_angles.x
		camera_rig.pivot.rotation.x = _hiding_angles.y
		_update_interaction(false)
		return
	rotate_y(intent.look_delta.x)
	camera_rig.apply_pitch(intent.look_delta.y)
	# 即使禁止主动移动，仍处理重力和外力。
	var result := movement.step(delta, intent, mode)
	if is_instance_valid(detection):
		detection.visual.posture = POSTURES[mode]
	footsteps.update(result)
	camera_rig.update_effects(result, mode == BMovementStateMachine.Mode.RUN, delta)
	_update_interaction(intent.interact_pressed)


func update_abilities(intent: BPlayerIntent, delta: float) -> BMovementStateMachine.Mode:
	# 仅有方向且允许奔跑时消耗体力。按键是否松开独立于操作权限。
	var mode := state_machine.decide(intent, can_perform(&"run"))
	stamina.update(delta, mode == BMovementStateMachine.Mode.RUN, Input.is_action_pressed("run"))
	if stamina.exhausted and mode == BMovementStateMachine.Mode.RUN:
		mode = state_machine.decide(intent, false)
	# 屏息耗尽时通过原有信号立即解除气息抑制。
	var holding := intent.breath_held and can_perform(&"hold_breath")
	lung_capacity.update(delta, holding, Input.is_action_pressed("hold_breath"))
	breath.update(holding and not lung_capacity.exhausted)
	if is_instance_valid(hud):
		hud.show_reserves(stamina.ratio, lung_capacity.ratio)
	return mode


func _update_interaction(pressed: bool) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_set_prompt("")
		return
	if pressed and can_perform(&"interact") and is_instance_valid(interaction_manager):
		interaction_manager.try_interact(self, get_interaction_origin())
	if hiding_spot != null:
		# 独立玩家场景可以不挂载随身背包面板。
		var bag_hint := "　[B] 背包" if backpack_requested.has_connections() and can_perform(&"backpack") else ""
		_set_prompt("[E] 离开隐藏点　[Q] 按住屏息" + bag_hint)
	elif can_perform(&"interact") and is_instance_valid(interaction_manager):
		# 请求可能触发换房或打开面板，重新读取当前目标。
		var message := interaction_manager.get_interaction_prompt(self, get_interaction_origin())
		_set_prompt("" if message.is_empty() else "[E] " + message)
	else:
		_set_prompt("")


func _set_prompt(message: String) -> void:
	if message != _prompt:
		_prompt = message
		prompt_changed.emit(message)


func _on_room_changed(_room: BRoomData, number: int) -> void:
	feedback_requested.emit("已进入第 %d 间房" % number)


func teleport_to(destination: Transform3D) -> void:
	if is_instance_valid(hiding_spot):
		hiding_spot.force_exit()
	camera_rig.finish_view(false)
	global_transform = destination
	input_source.clear_transient()
	movement.reset_motion()
	state_machine.mode = BMovementStateMachine.Mode.IDLE
	if is_instance_valid(detection):
		detection.visual.posture = &"idle"
	footsteps.reset()
	camera_rig.reset_view()
	reset_physics_interpolation()
	_set_prompt("")
	if is_instance_valid(hud):
		hud.clear_room()


func get_view_camera() -> Camera3D:
	return camera_rig.camera


func get_interaction_origin() -> Node3D:
	return camera_rig.origin


func can_perform(action: StringName) -> bool:
	if not control.allows(action):
		return false
	if action == &"run":
		return run_enabled and not stamina.exhausted and (not overweight_blocks_run or not backpack.is_overweight())
	if action == &"hold_breath":
		return not lung_capacity.exhausted
	return true


func request_control(source: Node, actions: Array[StringName], show_cursor := false) -> BControlToken:
	return control.request(source, actions, show_cursor)


func release_control(token: BControlToken) -> void:
	control.release(token)


func set_controls_locked(locked: bool) -> void:
	if locked and _legacy == null:
		_legacy = request_control(self, [&"move", &"look", &"interact"])
	elif not locked:
		release_control(_legacy)
		_legacy = null


func can_use_item(id: StringName) -> bool:
	if not can_perform(&"use_item") or backpack.inventory.get_items().get(id, 0) <= 0:
		return false
	# 材料没有直接使用动作，躲藏时还须通过白名单。
	var item := GameManager.item_database.get_item(id)
	return item != null and item.category == &"消耗品" \
		and (hiding_spot == null or control.hiding_rules.can_use(id))


func request_item_use(id: StringName) -> bool:
	if not can_use_item(id):
		return false
	item_use_requested.emit(id)
	return true


## 隐藏点确认本次凭证完整后才移动角色，退出时恢复入口位置。
func begin_hiding(spot: BHidingSpot, anchor: Marker3D) -> void:
	# 切换角色位置前保存当前画面，支持淡出中立即再次进入。
	var previous := camera_rig.camera.global_transform
	hiding_spot = spot
	_outside_transform = global_transform
	_outside_pitch = camera_rig.pivot.rotation.x
	if is_instance_valid(anchor):
		global_position = anchor.global_position
		global_rotation = Vector3(0, anchor.global_rotation.y, 0)
	_hiding_yaw = rotation.y
	_hiding_angles = Vector2.ZERO
	velocity = Vector3.ZERO
	state_machine.mode = BMovementStateMachine.Mode.IDLE
	camera_rig.reset_view()
	if is_instance_valid(detection):
		detection.visual.posture = &"hiding"
	camera_rig.transition_view(previous, true)
	reset_physics_interpolation()


func end_hiding(spot: BHidingSpot, interrupted: bool) -> void:
	if hiding_spot != spot:
		return
	# 从当前显示的位置返回，即使玩家在过渡中提前离开。
	var previous := Transform3D.IDENTITY if interrupted else camera_rig.camera.global_transform
	hiding_spot = null
	global_transform = _outside_transform
	camera_rig.pivot.rotation.x = _outside_pitch
	if interrupted:
		camera_rig.finish_view(false)
	else:
		camera_rig.transition_view(previous, false)
	if is_instance_valid(detection):
		detection.visual.posture = &"idle"
	reset_physics_interpolation()
	_set_prompt("")


func exit_hiding() -> void:
	if is_instance_valid(hiding_spot):
		hiding_spot.leave()


func request_damage(amount: int) -> void:
	if amount <= 0 or health == 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)


func set_monster_locked(source: Node, locked: bool) -> void:
	threats.set_locked(source, locked)
