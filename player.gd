extends CharacterBody3D

@onready var head: Node3D = $Head
@onready var camera : Camera3D = $Head/Camera3D
@export var mouse_sens : float = 0.05
var mouse_vector : Vector2 = Vector2.ZERO

const acceleration : float = 12.0
const SPEED = 3.0
const JUMP_VELOCITY = 4.5


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_vector = event.relative


func _process(delta: float) -> void:
	head.rotate_y(deg_to_rad(-mouse_vector.x * mouse_sens))
	camera.rotate_x(deg_to_rad(-mouse_vector.y * mouse_sens))
	camera.rotation.x = clamp(camera.rotation.x,deg_to_rad(-75.0),deg_to_rad(75.0))
	mouse_vector = Vector2.ZERO
	
func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = lerp(velocity.x, direction.x * SPEED,acceleration * delta)
		velocity.z = lerp(velocity.z, direction.z * SPEED,acceleration * delta)
	else:
		velocity.x = lerp(velocity.x, 0.0,acceleration * delta)
		velocity.z = lerp(velocity.z, 0.0,acceleration * delta)

	move_and_slide()
