# 脚本中文名：第一人称玩家
# 脚本类型：Logic
# 脚本作用：控制玩家的第一人称视角、步行和房间交互。
# 创建者：Maluxiye

class_name BPlayer
extends CharacterBody3D

const MAX_LOOK_PITCH := deg_to_rad(89.0)

@export_range(0.1, 20.0, 0.1, "or_greater") var walk_speed := 4.0
@export_range(0.0001, 0.01, 0.0001) var mouse_sensitivity := 0.002
@export var room_manager: BRoomManager

@onready var _camera: Camera3D = $Camera3D
@onready var _prompt: Label = $InteractionHUD/Messages/Prompt
@onready var _feedback: Label = $InteractionHUD/Messages/Feedback
@onready var _feedback_timer: Timer = $InteractionHUD/FeedbackTimer


## 玩家节点就绪时捕获鼠标，启用第一人称视角控制。
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(room_manager):
		room_manager.feedback_requested.connect(_show_feedback)
		room_manager.room_changed.connect(_on_room_changed)
	_feedback_timer.timeout.connect(_feedback.hide)


## 处理未被界面消费的输入，切换鼠标捕获状态并更新朝向和俯仰角。
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		_camera.rotation.x = clampf(
			_camera.rotation.x - event.screen_relative.y * mouse_sensitivity,
			-MAX_LOOK_PITCH,
			MAX_LOOK_PITCH
		)


## 每个物理帧施加重力，并在鼠标被捕获时按玩家朝向处理步行输入。
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var movement := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		movement = Input.get_vector(
			"move_left", "move_right", "move_forward", "move_backward"
		)

	var direction := global_transform.basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * walk_speed
	velocity.z = direction.z * walk_speed
	move_and_slide()
	_update_interaction()


## 从相机位置查询交互提示，并在按下交互键时向房间管理器提交目标。
func _update_interaction() -> void:
	if not is_instance_valid(room_manager) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_prompt.hide()
		return

	var origin := _camera.global_position
	if Input.is_action_just_pressed("interact"):
		var target := room_manager.get_interaction_target(origin)
		if target != null:
			room_manager.interact(target, origin)

	var prompt := room_manager.get_interaction_prompt(_camera.global_position)
	_prompt.visible = not prompt.is_empty()
	_prompt.text = "[E] " + prompt


func _on_room_changed(_room: BRoomData, room_number: int) -> void:
	_camera.rotation.x = 0.0
	_show_feedback("已进入第 %d 间房" % room_number)


func _show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.show()
	_feedback_timer.start()
