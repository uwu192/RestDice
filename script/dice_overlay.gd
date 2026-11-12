extends Control

@onready var camera = $SubViewportContainer/SubViewport/Camera3D
@onready var subviewport = $SubViewportContainer/SubViewport
var is_dragging: bool = false
var grabbed_dice: RigidBody3D = null
var grab_depth: float = 0.0
const GRAB_POS_UNDER_CAMERA = 0.5
const ROTATION_SENSITIVITY = 0.2
var target_drag_pos: Vector3 = Vector3.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mouse_pos = event.position
			
			var ray_origin = camera.project_ray_origin(mouse_pos)
			var ray_normal = camera.project_ray_normal(mouse_pos)
			var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * 1000.0)
			
			var object = camera.get_world_3d().direct_space_state.intersect_ray(query)
			
			if object and object.collider is RigidBody3D:
				is_dragging = true
				grabbed_dice = object.collider
				
				grabbed_dice.gravity_scale = 0.0
				grabbed_dice.linear_velocity = Vector3.ZERO
				grabbed_dice.angular_velocity = Vector3.ZERO
				
				grab_depth = camera.global_position.distance_to(object.position)
				grab_depth -= GRAB_POS_UNDER_CAMERA

		else:
			if is_dragging and grabbed_dice:
				is_dragging = false
				grabbed_dice.gravity_scale = 1.0
				grabbed_dice = null

	elif event is InputEventMouseMotion:
		if is_dragging and grabbed_dice:
			var mouse_pos = event.position
			target_drag_pos = camera.project_position(mouse_pos, grab_depth)
			grabbed_dice.angular_velocity.z = -event.relative.y * ROTATION_SENSITIVITY
			grabbed_dice.angular_velocity.z = -event.relative.x * ROTATION_SENSITIVITY
			grabbed_dice.angular_velocity.x = event.relative.y * ROTATION_SENSITIVITY
			grabbed_dice.angular_velocity.y = event.relative.x * ROTATION_SENSITIVITY

func _physics_process(delta: float) -> void:
	if is_dragging and grabbed_dice:
		var direction = target_drag_pos - grabbed_dice.global_position
		grabbed_dice.linear_velocity = direction * 20
		
