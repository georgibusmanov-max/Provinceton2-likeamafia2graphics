extends CharacterBody3D
## Temporary human-scale controller. No final art or animation.
@export var walk_speed: float = 4.5
@export var run_speed: float = 7.0
@export var initial_yaw: float = 0.0
var qa_direction := Vector3.ZERO
var qa_mode := false
var yaw := 0.0
var pitch := -0.10
@onready var pivot: Node3D = $Pivot
@onready var arm: SpringArm3D = $Pivot/Arm

func _ready() -> void:
	yaw = initial_yaw
	qa_mode = OS.get_cmdline_user_args().has("--qa")
	arm.add_excluded_object(get_rid())
	floor_snap_length = 0.45
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(45.0)
	if not qa_mode and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if qa_mode:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clampf(pitch - event.relative.y * 0.003, -0.8, 0.55)
		_update_camera()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _update_camera() -> void:
	pivot.rotation = Vector3(pitch, yaw, 0.0)

func _physics_process(delta: float) -> void:
	var direction := qa_direction
	var speed := walk_speed
	if not qa_mode:
		var x := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		var z := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		direction = Basis(Vector3.UP, yaw) * Vector3(x, 0, z)
		if Input.is_physical_key_pressed(KEY_SHIFT):
			speed = run_speed
	direction.y = 0.0
	direction = direction.limit_length(1.0)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= 9.81 * delta
	elif velocity.y < 0:
		velocity.y = -0.1
	move_and_slide()
