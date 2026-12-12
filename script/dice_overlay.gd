extends Control

signal roll_consumed()
signal roll_finished(reward_name: String, winning_face: String)

@onready var camera: Camera3D = $SubViewportContainer/SubViewport/Camera3D
@onready var sub_viewport: SubViewport = $SubViewportContainer/SubViewport
@onready var impact_particles: GPUParticles3D = $SubViewportContainer/SubViewport/ImpactParticles
@onready var impact_audio: AudioStreamPlayer = $ImpactAudio
@onready var tier3_vignette: TextureRect = get_node_or_null("Tier3Vignette") as TextureRect
@onready var scene_omni_light: OmniLight3D = get_node_or_null("OmniLight3D") as OmniLight3D

@export var impact_sounds: Array[AudioStream] = []

@export_group("Dice Tiers Configuration")
@export var tier_1_config: DiceConfig
@export var tier_2_config: DiceConfig
@export var tier_3_config: DiceConfig

@export_group("Throw & Drag Physics")
@export var dice_gravity_scale: float = 2.2
@export var rotation_sensitivity: float = 0.38
@export var min_throw_speed: float = 1350.0
@export var min_throw_drag_speed: float = 2.0
@export var min_throw_distance: float = 75.0
@export_range(0.0, 1.0, 0.01) var min_throw_straightness: float = 0.72
@export var throw_force_multiplier: float = 4.5
@export var min_launch_speed: float = 14.0
@export var max_throw_speed: float = 36.0
@export var drag_speed: float = 34.0
@export var max_drag_speed: float = 28.0
@export var velocity_smoothing: float = 20.0
@export var grab_hold_height: float = -0.15 # Độ cao Y cố định (mức tiêu chuẩn ở tâm phòng) cho mọi vị trí cầm xúc xắc

@export_group("Two-Phase Dynamic Damping")
@export var base_linear_damp: float = 0.04
@export var base_angular_damp: float = 0.14
@export var heavy_linear_damp: float = 3.8
@export var heavy_angular_damp: float = 6.0
@export var damp_trigger_linear_speed: float = 2.2
@export var damp_trigger_angular_speed: float = 6.5
@export var damp_blend_speed: float = 6.0
@export var settle_linear_threshold: float = 0.08
@export var settle_angular_threshold: float = 0.25
@export var settle_hold_time: float = 0.22

@export_group("Camera FOV & Shake")
@export var grab_fov_zoom: float = 5.0
@export var throw_fov_kick: float = 3.0
@export var throw_fov_kick_duration: float = 0.18
@export var result_fov_zoom: float = 25.0
@export var result_zoom_delay: float = 0.85
@export var fov_grab_speed: float = 8.0
@export var fov_throw_speed: float = 16.0
@export var fov_return_speed: float = 6.0
@export var fov_result_speed: float = 6.5
@export var result_focus_speed: float = 6.5
@export var shake_decay: float = 18.0

@export_group("Impact Audio & Feedback")
@export var min_impact_speed: float = 1.6
@export var roll_impact_min_speed: float = 1.9
@export var max_impact_speed_ref: float = 14.0
@export var angular_impact_weight: float = 0.2
@export var audio_cooldown_ms: int = 42
@export var pitch_heavy_impact: float = 0.90
@export var pitch_light_impact: float = 1.18
@export var pitch_random_jitter: float = 0.05

@export_group("Aura Light")
@export var aura_color_red: Color = Color("#ff1e42")
@export var aura_color_cyan: Color = Color("#00f5ff")
@export var aura_color_gold: Color = Color("#ffd166")
@export var aura_angular_threshold: float = 8.0
@export var color_lerp_speed: float = 10.0
@export var energy_lerp_speed: float = 8.0
@export var target_energy: float = 1.5
@export_range(0.0, 1.0, 0.05) var aura_grab_ratio: float = 0.30
@export_range(0.0, 1.0, 0.05) var aura_throw_start_ratio: float = 0.50
@export var aura_throw_pulse_speed: float = 14.0
@export_range(0.0, 0.5, 0.02) var aura_throw_pulse_amplitude: float = 0.16

@export_group("Tier 3 Atmosphere")
@export var tier3_light_energy: float = 0.25
@export var tier3_ambient_energy: float = 0.3
@export var tier3_vignette_alpha: float = 0.6
@export var atmosphere_transition_time: float = 0.4

@export_group("Tier 3 VFX")
@export var tier3_idle_emission: float = 0.25
@export var tier3_grab_emission: float = 1.2
@export var tier3_peak_emission: float = 2.5
@export var tier3_pulse_min_emission: float = 1.4
@export var tier3_pulse_duration: float = 0.45

const THROW_SAMPLE_WINDOW_MS: int = 120
const MAX_RELEASE_PAUSE_MS: int = 65
const ARENA_HALF_EXTENTS: Vector2 = Vector2(1.30, 0.70)
const ARENA_MIN_Y: float = -0.55
const ARENA_MAX_Y: float = 0.55

# Bộ phần thưởng dự phòng nếu chưa điền trong DiceConfig
const DEFAULT_FACE_REWARDS: Dictionary = {
	"Face1": "Nghỉ ngơi 15 phút 🎮",
	"Face2": "Bỏ qua 1 set Calisthenics 💪",
	"Face3": "Uống 1 ly sinh tố 🥤",
	"Face4": "Nghe nhạc Chill 30 phút 🎧",
	"Face5": "Được ngủ nướng thêm 10 phút 🛏️",
	"Face6": "Jackpot: Thư giãn tự do 30 phút 🏆"
}

var current_dice_type: String = "1"
var active_dice: RigidBody3D = null
var aura_light: OmniLight3D = null
var charge_particles: GPUParticles3D = null
var charge_process_material: ParticleProcessMaterial = null
var aura_tween: Tween = null
var aura_throw_initial_linear: float = 1.0
var aura_throw_initial_angular: float = 1.0
var aura_throw_progress: float = 0.0
var aura_pulse_time: float = 0.0
var aura_post_stop_base_energy: float = -1.0
var active_face_rewards: Dictionary = DEFAULT_FACE_REWARDS.duplicate()

var directional_light: DirectionalLight3D = null
var world_environment: WorldEnvironment = null
var base_light_energy: float = 1.0
var base_ambient_energy: float = 1.0
var _atmosphere_tween: Tween = null

var tier3_face_materials: Dictionary = {}
var _emission_tween: Tween = null
var _emission_pulse_tween: Tween = null

var base_fov: float = 75.0
var target_fov: float = 75.0
var current_fov_speed: float = 6.0
var throw_fov_kick_timer: float = 0.0
var base_camera_pos: Vector3 = Vector3.ZERO
var target_camera_pos: Vector3 = Vector3.ZERO
var is_focusing_result: bool = false

var shake_strength: float = 0.0
var last_impact_time: int = 0
var settle_timer: float = 0.0

var is_dragging: bool = false
var is_thrown: bool = false
var grabbed_dice: RigidBody3D = null
var thrown_dice: RigidBody3D = null
var drag_target_pos: Vector3 = Vector3.ZERO
var prev_drag_target_pos: Vector3 = Vector3.ZERO

var frame_mouse_delta: Vector2 = Vector2.ZERO
var mouse_velocity: Vector2 = Vector2.ZERO
var drag_velocity: Vector3 = Vector3.ZERO
var mouse_trail: Array[Dictionary] = []
var last_mouse_motion_time: int = 0

# Lưu vận tốc frame trước để tính xung lực va chạm ở cả góc, cạnh và mặt
var prev_linear_velocity: Vector3 = Vector3.ZERO
var prev_angular_velocity: Vector3 = Vector3.ZERO

func _ready() -> void:
	if camera:
		base_fov = camera.fov
		target_fov = base_fov
		current_fov_speed = fov_return_speed
		base_camera_pos = camera.global_position
		target_camera_pos = base_camera_pos

	active_dice = _find_dice_node()
	if active_dice:
		aura_light = active_dice.get_node_or_null("AuraLight") as OmniLight3D
		charge_particles = active_dice.get_node_or_null("ChargeParticles") as GPUParticles3D
		_setup_charge_particles_material()
		_setup_dice_collision(active_dice)
		_reset_dice_damping(active_dice)
		active_dice.gravity_scale = dice_gravity_scale
		prev_linear_velocity = active_dice.linear_velocity
		prev_angular_velocity = active_dice.angular_velocity
	else:
		push_warning("Không tìm thấy RigidBody3D xúc xắc trong SubViewport!")

	_setup_tier3_atmosphere()

	# Xuất file cấu hình phần thưởng mặc định (nếu chưa có) và nạp đè phần thưởng từ user://rewards_config.json
	var tier_configs: Dictionary = {
		"1": tier_1_config,
		"2": tier_2_config,
		"3": tier_3_config
	}
	RewardCatalog.export_default_rewards_if_missing(tier_configs)
	RewardCatalog.load_and_apply_user_rewards(tier_configs)

	# Áp dụng loại xúc xắc đã được truyền vào từ MainScreen trước khi add_child
	_apply_dice_config(current_dice_type)

func _exit_tree() -> void:
	_kill_emission_tweens()

# Hàm được MainScreen gọi khi chọn loại xúc xắc ("1", "2", "3")
func set_dice_type(type: String) -> void:
	current_dice_type = type
	if is_node_ready():
		_apply_dice_config(current_dice_type)

func _reset_dice_damping(dice: RigidBody3D) -> void:
	if dice == null:
		return
	dice.linear_damp = base_linear_damp
	dice.angular_damp = base_angular_damp

func _find_dice_node() -> RigidBody3D:
	if not sub_viewport:
		return null
	for child in sub_viewport.get_children():
		if child is RigidBody3D:
			return child
	return null

func _get_config_for_type(type: String) -> DiceConfig:
	match type:
		"1":
			return tier_1_config
		"2":
			return tier_2_config
		"3":
			return tier_3_config
		_:
			return tier_1_config

func _find_dice_mesh(dice: RigidBody3D) -> MeshInstance3D:
	# Tìm sâu vào cả scene con của file dice.glb mà không cần "Make Local"
	var meshes := dice.find_children("*", "MeshInstance3D", true, false)
	if not meshes.is_empty():
		return meshes[0] as MeshInstance3D
	return null

func _find_surface_index_by_name(mesh: Mesh, target_name: String) -> int:
	var target_lower := target_name.to_lower()
	for idx in range(mesh.get_surface_count()):
		# 1. Kiểm tra tên Surface (Godot 4 tự lấy tên Material từ Blender .glb)
		if mesh.surface_get_name(idx).to_lower() == target_lower:
			return idx
		# 2. Dự phòng: kiểm tra tên Resource của Material gốc
		var base_mat := mesh.surface_get_material(idx)
		if base_mat and base_mat.resource_name.to_lower() == target_lower:
			return idx
	return -1

func _apply_dice_config(type: String) -> void:
	active_face_rewards = DEFAULT_FACE_REWARDS.duplicate()
	_kill_emission_tweens()
	tier3_face_materials.clear()
	_apply_tier3_atmosphere(type == "3")

	var config: DiceConfig = _get_config_for_type(type)
	if config == null:
		push_warning("Chưa gán DiceConfig cho loại roll '%s' ngoài Inspector. Đang dùng mặt mặc định." % type)
		return

	# 1. Cập nhật từ điển phần thưởng theo hạng roll
	for i in range(min(config.face_rewards.size(), 6)):
		var reward_text := config.face_rewards[i].strip_edges()
		if not reward_text.is_empty():
			active_face_rewards["Face" + str(i + 1)] = reward_text

	if active_dice == null:
		active_dice = _find_dice_node()
	if active_dice == null:
		return

	if aura_light == null:
		aura_light = active_dice.get_node_or_null("AuraLight") as OmniLight3D
	if charge_particles == null:
		charge_particles = active_dice.get_node_or_null("ChargeParticles") as GPUParticles3D
	_setup_charge_particles_material()
	if aura_light:
		if aura_tween and aura_tween.is_running():
			aura_tween.kill()
		aura_light.visible = (type == "3")
		aura_light.light_energy = 0.0
		aura_light.light_color = aura_color_cyan
		aura_throw_progress = 0.0
		aura_pulse_time = 0.0
		aura_post_stop_base_energy = -1.0
	if charge_particles:
		charge_particles.emitting = false

	var dice_mesh := _find_dice_mesh(active_dice)
	if dice_mesh == null or dice_mesh.mesh == null:
		push_warning("Không tìm thấy MeshInstance3D bên trong xúc xắc!")
		return

	# 2. Gán từng ảnh lên đúng Surface Material từ Face1 đến Face6
	var tint_color: Color = config.body_color if config.override_body_color else Color.WHITE
	for i in range(min(config.face_textures.size(), 6)):
		var new_tex: Texture2D = config.face_textures[i]
		if new_tex == null:
			continue

		var face_name := "Face" + str(i + 1)
		var surface_idx := _find_surface_index_by_name(dice_mesh.mesh, face_name)
		if surface_idx == -1:
			# Nếu quên đặt tên Material trong Blender thì lùi về đúng thứ tự slot 0..5
			surface_idx = i

		if surface_idx < dice_mesh.mesh.get_surface_count():
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = new_tex
			mat.albedo_color = tint_color
			# Tạo độ bóng nhẹ cho bề mặt nhựa/acrylic để các góc bo bắt sáng đẹp hơn
			mat.roughness = 0.32
			mat.metallic = 0.05
			if type == "3":
				mat.emission_enabled = true
				if config.face_emission_masks.size() > i and config.face_emission_masks[i] != null:
					mat.emission_texture = config.face_emission_masks[i]
				else:
					mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = tier3_idle_emission
				tier3_face_materials[face_name] = mat
			dice_mesh.set_surface_override_material(surface_idx, mat)

func _input(event: InputEvent) -> void:
	if is_thrown:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_grab_dice(_get_viewport_mouse_pos(event.position))
		elif is_dragging and grabbed_dice:
			_release_dice()
	elif event is InputEventMouseMotion and is_dragging and grabbed_dice:
		_drag_dice(event)

func _get_viewport_mouse_pos(fallback_pos: Vector2) -> Vector2:
	if sub_viewport:
		return sub_viewport.get_mouse_position()
	return fallback_pos

func _clamp_to_arena(pos: Vector3) -> Vector3:
	return Vector3(
		clamp(pos.x, -ARENA_HALF_EXTENTS.x, ARENA_HALF_EXTENTS.x),
		clamp(pos.y, ARENA_MIN_Y, ARENA_MAX_Y),
		clamp(pos.z, -ARENA_HALF_EXTENTS.y, ARENA_HALF_EXTENTS.y)
	)

func _project_mouse_to_grab_plane(mouse_pos: Vector2) -> Vector3:
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_normal: Vector3 = camera.project_ray_normal(mouse_pos)
	var hold_y: float = clamp(grab_hold_height, ARENA_MIN_Y, ARENA_MAX_Y)
	var grab_plane := Plane(Vector3.UP, hold_y)
	var hit_pos = grab_plane.intersects_ray(ray_origin, ray_normal)
	if hit_pos != null:
		return _clamp_to_arena(hit_pos)
	return Vector3(0.0, hold_y, 0.0)

func _try_grab_dice(mouse_pos: Vector2) -> void:
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_normal = camera.project_ray_normal(mouse_pos)
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * 1000.0)
	query.collision_mask = 2 # Bỏ qua tường/trần (Layer 1), chỉ bắt xúc xắc (Layer 2)
	var result = camera.get_world_3d().direct_space_state.intersect_ray(query)

	if result and result.collider is RigidBody3D:
		is_dragging = true
		grabbed_dice = result.collider
		active_dice = grabbed_dice
		_setup_dice_collision(grabbed_dice)
		_reset_dice_damping(grabbed_dice)

		grabbed_dice.sleeping = false
		grabbed_dice.gravity_scale = 0.0
		grabbed_dice.linear_velocity = Vector3.ZERO
		grabbed_dice.angular_velocity = Vector3.ZERO
		prev_linear_velocity = Vector3.ZERO
		prev_angular_velocity = Vector3.ZERO

		drag_target_pos = _project_mouse_to_grab_plane(mouse_pos)
		prev_drag_target_pos = drag_target_pos

		frame_mouse_delta = Vector2.ZERO
		mouse_velocity = Vector2.ZERO
		drag_velocity = Vector3.ZERO
		mouse_trail.clear()
		mouse_trail.append({ "pos": mouse_pos, "time": Time.get_ticks_msec() })
		last_mouse_motion_time = 0

		# Camera FOV: thu hẹp nhẹ khi cầm để tạo cảm giác "lên dây cót"
		throw_fov_kick_timer = 0.0
		target_fov = base_fov - grab_fov_zoom
		current_fov_speed = fov_grab_speed

		if current_dice_type == "3" and charge_particles != null:
			var grab_face_color: Color = _get_aura_color_for_face(_get_top_face_name(grabbed_dice))
			if charge_process_material != null:
				charge_process_material.color = grab_face_color
			charge_particles.emitting = true

		if current_dice_type == "3" and not tier3_face_materials.is_empty():
			_kill_emission_tweens()
			_emission_tween = create_tween().set_parallel(true)
			for mat in tier3_face_materials.values():
				_emission_tween.tween_property(mat, "emission_energy_multiplier", tier3_grab_emission, 0.2)\
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		_play_grab_sound()

func _is_intentional_throw() -> bool:
	var now := Time.get_ticks_msec()
	# 1. Nếu người chơi đã dừng tay một nhịp ngắn trước khi nhả chuột -> thả nhẹ
	if last_mouse_motion_time == 0 or (now - last_mouse_motion_time) > MAX_RELEASE_PAUSE_MS:
		return false

	# 2. Phải đạt đồng thời tốc độ vẩy chuột lẫn tốc độ di chuyển 3D của xúc xắc
	if mouse_velocity.length() < min_throw_speed or drag_velocity.length() < min_throw_drag_speed:
		return false

	# 3. Phân tích quỹ đạo trong cửa sổ thời gian gần nhất để phân biệt "xoay xoay" với "vẩy ném"
	while mouse_trail.size() > 2 and (now - mouse_trail[0]["time"]) > THROW_SAMPLE_WINDOW_MS:
		mouse_trail.pop_front()

	if mouse_trail.size() < 2:
		return false

	var first_pos: Vector2 = mouse_trail[0]["pos"]
	var last_pos: Vector2 = mouse_trail[mouse_trail.size() - 1]["pos"]
	var net_distance: float = first_pos.distance_to(last_pos)
	if net_distance < min_throw_distance:
		return false

	var total_path: float = 0.0
	for i in range(1, mouse_trail.size()):
		total_path += (mouse_trail[i]["pos"] as Vector2).distance_to(mouse_trail[i - 1]["pos"] as Vector2)

	if total_path <= 0.001:
		return false

	var straightness: float = net_distance / total_path
	return straightness >= min_throw_straightness

func _release_dice() -> void:
	_reset_dice_damping(grabbed_dice)

	if _is_intentional_throw():
		is_thrown = true
		settle_timer = 0.0
		thrown_dice = grabbed_dice
		thrown_dice.gravity_scale = dice_gravity_scale

		var throw_vel: Vector3 = (drag_velocity * throw_force_multiplier).limit_length(max_throw_speed)
		# Bảo đảm đủ tốc độ ngang tối thiểu để xúc xắc bật qua nhiều mặt tường
		var horiz_vel := Vector2(throw_vel.x, throw_vel.z)
		var horizontal_speed := horiz_vel.length()
		if horizontal_speed > 0.01 and horizontal_speed < min_launch_speed:
			horiz_vel = horiz_vel.normalized() * min_launch_speed
			throw_vel.x = horiz_vel.x
			throw_vel.z = horiz_vel.y
			horizontal_speed = min_launch_speed
		# Tập trung năng lượng theo phương ngang kết hợp độ vồng vừa đủ để bay bổng mà không bị cụng trần mất đà
		throw_vel.y = clamp(throw_vel.y + horizontal_speed * 0.14 + 0.6, 0.5, 3.8)
		thrown_dice.linear_velocity = throw_vel

		# Tạo xoáy tự nhiên theo hướng ném kết hợp xoay ngẫu nhiên dứt khoát
		var directional_spin := Vector3(throw_vel.z, 0.0, -throw_vel.x) * 2.6
		var random_spin := Vector3(randf_range(-20.0, 20.0), randf_range(-18.0, 18.0), randf_range(-20.0, 20.0))
		thrown_dice.angular_velocity = directional_spin + random_spin

		prev_linear_velocity = thrown_dice.linear_velocity
		prev_angular_velocity = thrown_dice.angular_velocity

		# Aura Light Tier 3: nhảy lên mức 50% khi bắt đầu ném và lưu tốc độ đầu để tăng dần tới 100%
		if current_dice_type == "3" and aura_light != null:
			aura_throw_initial_linear = max(thrown_dice.linear_velocity.length(), 0.001)
			aura_throw_initial_angular = max(thrown_dice.angular_velocity.length(), 0.001)
			aura_throw_progress = 0.0
			aura_pulse_time = 0.0
			aura_post_stop_base_energy = -1.0
			aura_light.light_energy = max(aura_light.light_energy, target_energy * aura_throw_start_ratio)

		# Camera FOV: bung rộng nhanh tạo cú "kick" khi ném rồi dịu về base_fov
		target_fov = base_fov + throw_fov_kick
		current_fov_speed = fov_throw_speed
		throw_fov_kick_timer = throw_fov_kick_duration

		emit_signal("roll_consumed")
	else:
		grabbed_dice.linear_velocity = Vector3.ZERO
		grabbed_dice.angular_velocity = Vector3.ZERO
		grabbed_dice.gravity_scale = dice_gravity_scale
		prev_linear_velocity = Vector3.ZERO
		prev_angular_velocity = Vector3.ZERO

		# Thả nhẹ không ném -> trả FOV về bình thường
		throw_fov_kick_timer = 0.0
		target_fov = base_fov
		current_fov_speed = fov_return_speed

	if charge_particles != null:
		charge_particles.emitting = false

	mouse_trail.clear()
	is_dragging = false
	grabbed_dice = null

func _drag_dice(event: InputEventMouseMotion) -> void:
	var mouse_pos := _get_viewport_mouse_pos(event.position)
	drag_target_pos = _project_mouse_to_grab_plane(mouse_pos)
	frame_mouse_delta += event.relative

	var now := Time.get_ticks_msec()
	last_mouse_motion_time = now
	mouse_trail.append({ "pos": mouse_pos, "time": now })
	while mouse_trail.size() > 2 and (now - mouse_trail[0]["time"]) > THROW_SAMPLE_WINDOW_MS:
		mouse_trail.pop_front()

	grabbed_dice.angular_velocity.x = event.relative.y * rotation_sensitivity
	grabbed_dice.angular_velocity.y = event.relative.x * rotation_sensitivity
	grabbed_dice.angular_velocity.z = -event.relative.x * (rotation_sensitivity * 0.35)

func _setup_dice_collision(dice: RigidBody3D) -> void:
	dice.contact_monitor = true
	dice.max_contacts_reported = 8
	var bound_callable := _on_dice_body_entered.bind(dice)
	if not dice.body_entered.is_connected(bound_callable):
		dice.body_entered.connect(bound_callable)

func _on_dice_body_entered(_body: Node, dice: RigidBody3D) -> void:
	if is_dragging:
		return

	# Dùng vận tốc lớn hơn giữa trước và sau va chạm để không bị hụt tiếng ở cú nảy nhanh
	var impact_speed: float = max(
		dice.linear_velocity.length(),
		prev_linear_velocity.length()
	)
	_trigger_impact_feedback(dice, impact_speed)

func _trigger_impact_feedback(dice: RigidBody3D, impact_speed: float) -> void:
	if impact_speed < min_impact_speed:
		return

	var current_time := Time.get_ticks_msec()
	if current_time - last_impact_time < audio_cooldown_ms:
		return
	last_impact_time = current_time

	# Rung camera sắc nét theo lực va chạm, thể hiện độ đầm của xúc xắc trong phòng lớn
	shake_strength = max(shake_strength, clamp(impact_speed * 0.02, 0.018, 0.16))
	if impact_particles:
		impact_particles.global_position = dice.global_position
		impact_particles.restart()
		impact_particles.emitting = true

	_play_impact_sound(impact_speed)

func _play_grab_sound() -> void:
	if impact_sounds.is_empty() or impact_audio == null:
		return
	impact_audio.stream = impact_sounds.pick_random()
	impact_audio.pitch_scale = randf_range(1.18, 1.32)
	impact_audio.volume_db = -14.0
	impact_audio.play()

func _play_impact_sound(impact_speed: float) -> void:
	if impact_sounds.is_empty() or impact_audio == null:
		return

	impact_audio.stream = impact_sounds.pick_random()

	# Đập mạnh nghe trầm & đầm (~0.85–0.95), lăn cạnh nhẹ lúc sắp dừng nghe thanh & cao (~1.10–1.25)
	var speed_t: float = clamp(
		inverse_lerp(min_impact_speed, max_impact_speed_ref, impact_speed),
		0.0,
		1.0
	)
	var base_pitch: float = lerp(pitch_light_impact, pitch_heavy_impact, speed_t)
	impact_audio.pitch_scale = clamp(
		base_pitch + randf_range(-pitch_random_jitter, pitch_random_jitter),
		0.75,
		1.4
	)
	impact_audio.volume_db = lerp(-16.0, 1.0, speed_t)

	impact_audio.play()

func _update_dynamic_damping(dice: RigidBody3D, delta: float) -> void:
	var lin_speed: float = dice.linear_velocity.length()
	var ang_speed: float = dice.angular_velocity.length()
	var blend_alpha: float = 1.0 - exp(-damp_blend_speed * delta)

	if lin_speed < damp_trigger_linear_speed and ang_speed < damp_trigger_angular_speed:
		# Pha tốc độ thấp: tăng dần damping theo mức độ chậm lại để xúc xắc đầm, bám sàn và dừng gọn
		var lin_factor: float = 1.0 - clamp(lin_speed / max(damp_trigger_linear_speed, 0.001), 0.0, 1.0)
		var ang_factor: float = 1.0 - clamp(ang_speed / max(damp_trigger_angular_speed, 0.001), 0.0, 1.0)
		var slow_factor: float = max(lin_factor, ang_factor)

		var target_lin_damp: float = lerp(base_linear_damp, heavy_linear_damp, slow_factor)
		var target_ang_damp: float = lerp(base_angular_damp, heavy_angular_damp, slow_factor)
		dice.linear_damp = lerp(dice.linear_damp, target_lin_damp, blend_alpha)
		dice.angular_damp = lerp(dice.angular_damp, target_ang_damp, blend_alpha)
	else:
		# Pha tốc độ cao: giữ damping thấp để nảy giòn và giữ đà bật đa tường
		dice.linear_damp = lerp(dice.linear_damp, base_linear_damp, blend_alpha)
		dice.angular_damp = lerp(dice.angular_damp, base_angular_damp, blend_alpha)

func _process(delta: float) -> void:
	if camera == null:
		return

	# 1. Nội suy Camera FOV theo trạng thái (frame-rate independent, độc lập với h_offset/v_offset)
	if throw_fov_kick_timer > 0.0:
		throw_fov_kick_timer -= delta
		if throw_fov_kick_timer <= 0.0 and is_thrown and thrown_dice != null:
			target_fov = base_fov
			current_fov_speed = fov_return_speed

	var fov_alpha: float = 1.0 - exp(-current_fov_speed * delta)
	camera.fov = lerp(camera.fov, target_fov, fov_alpha)

	# 2. Di chuyển mượt camera thẳng tới tâm xúc xắc khi zoom kết quả
	if is_focusing_result:
		var focus_alpha: float = 1.0 - exp(-result_focus_speed * delta)
		camera.global_position = camera.global_position.lerp(target_camera_pos, focus_alpha)

	# 3. Rung camera bằng h_offset & v_offset
	if shake_strength > 0.002:
		camera.h_offset = randf_range(-shake_strength, shake_strength)
		camera.v_offset = randf_range(-shake_strength, shake_strength)
		shake_strength = lerp(shake_strength, 0.0, 1.0 - exp(-shake_decay * delta))
	else:
		shake_strength = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	# 4. Dynamic Aura Light cho Tier 3 (0% nghỉ -> 30% khi cầm -> 50% khi ném -> tăng dần tới 100% lúc dừng)
	if current_dice_type == "3" and active_dice != null and aura_light != null:
		var energy_alpha: float = 1.0 - exp(-energy_lerp_speed * delta)
		var color_alpha: float = 1.0 - exp(-color_lerp_speed * delta)

		if is_dragging:
			# Cầm xúc xắc lên -> bật ánh sáng ở mức 30% và đổi màu particle theo mặt chính diện đang cầm
			var grab_energy: float = target_energy * aura_grab_ratio
			aura_light.light_energy = lerp(aura_light.light_energy, grab_energy, energy_alpha)
			var top_face: String = _get_top_face_name(active_dice)
			var face_color: Color = _get_aura_color_for_face(top_face)
			aura_light.light_color = aura_light.light_color.lerp(face_color, color_alpha)
			if charge_process_material != null:
				charge_process_material.color = charge_process_material.color.lerp(face_color, color_alpha)
		elif is_thrown and not active_dice.sleeping:
			# Đã ném -> tăng dần từ 50% lên 100% kèm nhấp nháy ánh sáng nhẹ trong lúc lăn
			var lin_ratio: float = clamp(active_dice.linear_velocity.length() / aura_throw_initial_linear, 0.0, 1.0)
			var ang_ratio: float = clamp(active_dice.angular_velocity.length() / aura_throw_initial_angular, 0.0, 1.0)
			var stop_progress: float = 1.0 - (0.5 * lin_ratio + 0.5 * ang_ratio)
			aura_throw_progress = max(aura_throw_progress, clamp(stop_progress, 0.0, 1.0))

			aura_pulse_time += delta * aura_throw_pulse_speed
			var pulse_multiplier: float = 1.0 + sin(aura_pulse_time) * aura_throw_pulse_amplitude
			var desired_energy: float = lerp(target_energy * aura_throw_start_ratio, target_energy, aura_throw_progress) * pulse_multiplier
			aura_light.light_energy = lerp(aura_light.light_energy, desired_energy, energy_alpha)

			# Chỉ đổi màu theo mặt ngửa khi tốc độ xoay dưới ngưỡng để tránh chớp nháy
			if active_dice.angular_velocity.length() < aura_angular_threshold:
				var top_face: String = _get_top_face_name(active_dice)
				var target_color: Color = _get_aura_color_for_face(top_face)
				aura_light.light_color = aura_light.light_color.lerp(target_color, color_alpha)
		elif is_thrown and aura_post_stop_base_energy > 0.0 and (aura_tween == null or not aura_tween.is_running()):
			# Duy trì nhấp nháy ánh sáng nhẹ sau khi dừng cho đến khi scene dice_overlay được tắt
			aura_pulse_time += delta * aura_throw_pulse_speed
			var pulse_multiplier: float = 1.0 + sin(aura_pulse_time) * aura_throw_pulse_amplitude
			var desired_energy: float = aura_post_stop_base_energy * pulse_multiplier
			aura_light.light_energy = lerp(aura_light.light_energy, desired_energy, energy_alpha)
		elif not is_thrown:
			# Chưa ném / vừa thả nhẹ -> tắt dần về 0%
			aura_light.light_energy = lerp(aura_light.light_energy, 0.0, energy_alpha)

func _physics_process(delta: float) -> void:
	if is_dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if grabbed_dice != null:
			_release_dice()
		else:
			is_dragging = false

	if is_thrown and thrown_dice != null:
		if thrown_dice.sleeping:
			_on_dice_stopped()
		else:
			_update_dynamic_damping(thrown_dice, delta)
			if not thrown_dice.get_colliding_bodies().is_empty() \
					and thrown_dice.linear_velocity.length() < settle_linear_threshold \
					and thrown_dice.angular_velocity.length() < settle_angular_threshold:
				settle_timer += delta
				if settle_timer >= settle_hold_time:
					thrown_dice.linear_velocity = Vector3.ZERO
					thrown_dice.angular_velocity = Vector3.ZERO
					thrown_dice.sleeping = true
					_on_dice_stopped()
			else:
				settle_timer = 0.0

	if is_dragging and grabbed_dice != null:
		var direction = drag_target_pos - grabbed_dice.global_position
		grabbed_dice.linear_velocity = (direction * drag_speed).limit_length(max_drag_speed)

		var weight = min(delta * velocity_smoothing, 1.0)
		var instant_mouse_vel = frame_mouse_delta / delta
		mouse_velocity = mouse_velocity.lerp(instant_mouse_vel, weight)
		frame_mouse_delta = Vector2.ZERO

		var instant_drag_vel = (drag_target_pos - prev_drag_target_pos) / delta
		drag_velocity = drag_velocity.lerp(instant_drag_vel, weight)
		prev_drag_target_pos = drag_target_pos
	elif active_dice != null and not active_dice.sleeping:
		# Bắt mọi cú đập góc/cạnh hoặc lật mặt đủ mạnh khi xúc xắc vẫn đang tiếp xúc sàn/tường
		if not active_dice.get_colliding_bodies().is_empty():
			var linear_delta: float = (active_dice.linear_velocity - prev_linear_velocity).length()
			var angular_delta: float = (active_dice.angular_velocity - prev_angular_velocity).length() * angular_impact_weight
			var total_impact: float = linear_delta + angular_delta
			if total_impact >= roll_impact_min_speed:
				_trigger_impact_feedback(active_dice, total_impact)

		prev_linear_velocity = active_dice.linear_velocity
		prev_angular_velocity = active_dice.angular_velocity

func _get_top_face_name(dice: RigidBody3D) -> String:
	var faces_node = dice.get_node_or_null("Faces")
	if faces_node == null:
		push_warning("Không tìm thấy node 'Faces' làm con của xúc xắc!")
		return ""

	var top_face_name: String = ""
	var highest_y: float = -INF

	for face in faces_node.get_children():
		if face is Node3D:
			if face.global_position.y > highest_y:
				highest_y = face.global_position.y
				top_face_name = face.name

	return top_face_name

func _on_dice_stopped() -> void:
	var stopped_dice = thrown_dice
	thrown_dice = null

	# Hướng camera thẳng về đúng vị trí xúc xắc dừng và zoom FOV cận cảnh trước khi hiện Popup thưởng
	throw_fov_kick_timer = 0.0
	target_fov = max(base_fov - result_fov_zoom, 25.0)
	current_fov_speed = fov_result_speed
	if stopped_dice != null:
		target_camera_pos = Vector3(stopped_dice.global_position.x, base_camera_pos.y, stopped_dice.global_position.z)
		is_focusing_result = true

	var winning_face = _get_top_face_name(stopped_dice)
	var final_reward = active_face_rewards.get(winning_face, "Không xác định được mặt xúc xắc")

	if current_dice_type == "3" and aura_light != null:
		_finalize_aura_light(winning_face, final_reward)

	if current_dice_type == "3" and not tier3_face_materials.is_empty():
		_finalize_tier3_emission(winning_face)

	# Chờ hiệu ứng zoom cận mặt xúc xắc hoàn tất rồi mới phát tín hiệu mở Popup phần thưởng
	await get_tree().create_timer(result_zoom_delay).timeout

	print("Loại roll: ", current_dice_type, " | Mặt ngửa: ", winning_face, " -> Phần thưởng: ", final_reward)
	emit_signal("roll_finished", final_reward, winning_face)

	await get_tree().create_timer(2.0).timeout
	queue_free()

func _setup_charge_particles_material() -> void:
	if charge_particles == null or charge_process_material != null:
		return
	if charge_particles.process_material is ParticleProcessMaterial:
		charge_process_material = charge_particles.process_material.duplicate() as ParticleProcessMaterial
		charge_particles.process_material = charge_process_material

func _get_aura_color_for_face(face_name: String) -> Color:
	match face_name:
		"Face1":
			return aura_color_red
		"Face6":
			return aura_color_gold
		_:
			return aura_color_cyan

func _finalize_aura_light(winning_face: String, reward_name: String) -> void:
	if aura_tween and aura_tween.is_running():
		aura_tween.kill()

	aura_light.visible = true
	aura_light.light_color = _get_aura_color_for_face(winning_face)
	aura_light.light_energy = target_energy
	aura_post_stop_base_energy = -1.0
	aura_tween = create_tween()

	var resting_energy: float = target_energy
	if winning_face == "Face6" or "jackpot" in reward_name.to_lower():
		# Jackpot: nháy sáng mạnh rồi giữ rực rỡ và tiếp tục nhấp nháy nhẹ
		resting_energy = target_energy * 2
		aura_tween.tween_property(aura_light, "light_energy", target_energy * 3.2, 0.12)\
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		aura_tween.tween_property(aura_light, "light_energy", target_energy * 1.1, 0.16)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		aura_tween.tween_property(aura_light, "light_energy", target_energy * 2.6, 0.12)\
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		aura_tween.tween_property(aura_light, "light_energy", resting_energy, 0.35)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif winning_face == "Face1":
		# Mặt 1: chớp đỏ mạnh rồi hạ xuống mức đỏ mờ nhấp nháy nhẹ
		resting_energy = target_energy * 0.35
		aura_tween.tween_property(aura_light, "light_energy", target_energy * 2.4, 0.08)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		aura_tween.tween_property(aura_light, "light_energy", resting_energy, 0.65)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		# Các mặt thường: ổn định ở target_energy rồi tiếp tục nhấp nháy nhẹ
		resting_energy = target_energy
		aura_tween.tween_property(aura_light, "light_energy", resting_energy, 0.25)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	aura_tween.tween_callback(func():
		aura_post_stop_base_energy = resting_energy
	)

func _setup_tier3_atmosphere() -> void:
	if sub_viewport:
		world_environment = sub_viewport.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world_environment == null:
			var envs := sub_viewport.find_children("*", "WorldEnvironment", true, false)
			if not envs.is_empty():
				world_environment = envs[0] as WorldEnvironment

		var dir_lights := sub_viewport.find_children("*", "DirectionalLight3D", true, false)
		if not dir_lights.is_empty():
			directional_light = dir_lights[0] as DirectionalLight3D

	if directional_light == null:
		var root_dir_lights := find_children("*", "DirectionalLight3D", true, false)
		if not root_dir_lights.is_empty():
			directional_light = root_dir_lights[0] as DirectionalLight3D

	if directional_light:
		base_light_energy = directional_light.light_energy

	if scene_omni_light == null and sub_viewport:
		scene_omni_light = sub_viewport.get_node_or_null("OmniLight3D") as OmniLight3D
	if scene_omni_light:
		scene_omni_light.visible = true

	if world_environment and world_environment.environment:
		world_environment.environment = world_environment.environment.duplicate() as Environment
		base_ambient_energy = world_environment.environment.ambient_light_energy

	if tier3_vignette:
		tier3_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if tier3_vignette.texture == null:
			var grad := Gradient.new()
			grad.offsets = PackedFloat32Array([0.35, 1.0])
			grad.colors = PackedColorArray([
				Color(0.0, 0.0, 0.0, 0.0),
				Color(0.0, 0.0, 0.0, 1.0)
			])
			var tex := GradientTexture2D.new()
			tex.gradient = grad
			tex.width = 256
			tex.height = 256
			tex.fill = GradientTexture2D.FILL_RADIAL
			tex.fill_from = Vector2(0.5, 0.5)
			tex.fill_to = Vector2(0.5, 0.0)
			tier3_vignette.texture = tex
		tier3_vignette.modulate.a = 0.0
		tier3_vignette.visible = false

func _apply_tier3_atmosphere(is_tier3: bool) -> void:
	if _atmosphere_tween and _atmosphere_tween.is_running():
		_atmosphere_tween.kill()

	if scene_omni_light:
		scene_omni_light.visible = not is_tier3

	var has_env := world_environment != null and world_environment.environment != null
	if directional_light == null and not has_env and tier3_vignette == null:
		return

	_atmosphere_tween = create_tween().set_parallel(true)

	if directional_light:
		var target_light := tier3_light_energy if is_tier3 else base_light_energy
		_atmosphere_tween.tween_property(directional_light, "light_energy", target_light, atmosphere_transition_time)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if has_env:
		var target_ambient := tier3_ambient_energy if is_tier3 else base_ambient_energy
		_atmosphere_tween.tween_property(world_environment.environment, "ambient_light_energy", target_ambient, atmosphere_transition_time)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if tier3_vignette:
		if is_tier3:
			tier3_vignette.visible = true
			_atmosphere_tween.tween_property(tier3_vignette, "modulate:a", tier3_vignette_alpha, atmosphere_transition_time)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			_atmosphere_tween.tween_property(tier3_vignette, "modulate:a", 0.0, atmosphere_transition_time)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_atmosphere_tween.chain().tween_callback(func():
				if tier3_vignette:
					tier3_vignette.visible = false
			)

func _kill_emission_tweens() -> void:
	if _emission_tween and _emission_tween.is_running():
		_emission_tween.kill()
	_emission_tween = null
	if _emission_pulse_tween and _emission_pulse_tween.is_running():
		_emission_pulse_tween.kill()
	_emission_pulse_tween = null

func _finalize_tier3_emission(winning_face: String) -> void:
	_kill_emission_tweens()
	_emission_tween = create_tween().set_parallel(true)

	for face_name in tier3_face_materials.keys():
		var mat: StandardMaterial3D = tier3_face_materials[face_name]
		if face_name == winning_face:
			_emission_tween.tween_property(mat, "emission_energy_multiplier", tier3_peak_emission, 0.15)\
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_emission_tween.tween_property(mat, "emission_energy_multiplier", tier3_idle_emission, 0.25)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if tier3_face_materials.has(winning_face):
		var winning_mat: StandardMaterial3D = tier3_face_materials[winning_face]
		_emission_tween.chain().tween_callback(func():
			if not is_inside_tree() or winning_mat == null:
				return
			if _emission_pulse_tween and _emission_pulse_tween.is_running():
				_emission_pulse_tween.kill()
			_emission_pulse_tween = create_tween().set_loops()
			_emission_pulse_tween.tween_property(winning_mat, "emission_energy_multiplier", tier3_pulse_min_emission, tier3_pulse_duration)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_emission_pulse_tween.tween_property(winning_mat, "emission_energy_multiplier", tier3_peak_emission, tier3_pulse_duration)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		)
