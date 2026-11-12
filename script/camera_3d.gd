extends Camera3D

const SPEED = 10.0

func _process(delta: float) -> void:
	# Bấm W A S D để bay lượn
	if Input.is_physical_key_pressed(KEY_W):
		translate(Vector3(0, 0, -SPEED * delta))
	if Input.is_physical_key_pressed(KEY_S):
		translate(Vector3(0, 0, SPEED * delta))
	if Input.is_physical_key_pressed(KEY_A):
		translate(Vector3(-SPEED * delta, 0, 0))
	if Input.is_physical_key_pressed(KEY_D):
		translate(Vector3(SPEED * delta, 0, 0))
		
	# Bấm Q và E để bay lên / hạ xuống
	if Input.is_physical_key_pressed(KEY_E):
		translate(Vector3(0, SPEED * delta, 0))
	if Input.is_physical_key_pressed(KEY_Q):
		translate(Vector3(0, -SPEED * delta, 0))
