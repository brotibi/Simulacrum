extends CharacterBody3D

@export var npc_display_name: String = "Lost Wanderer"
@export var behavior_mode: String = "idle" # idle, wander, chase_player, friendly_static
@export var walk_speed: float = 1.6
@export var detection_range: float = 8.5
@export var wander_radius: float = 4.0

@export var anim_style: String = "idle_breathe" # idle_breathe, eerie_twitch, walk_cycle, limp_shamble, none
@export var anim_speed: float = 1.0
@export var head_twitch_intensity: float = 0.35

@export var interactable: bool = true
@export var interact_prompt: String = "[E] Talk"
@export var dialogue_lines: PackedStringArray = PackedStringArray([
	"Have you seen a little girl around here...?",
	"The fog... it never lifts in this place."
])

@export var is_studio_preview: bool = false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _anim_time: float = 0.0
var _spawn_origin: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _wander_wait_timer: float = 1.5
var _dialogue_index: int = -1
var _twitch_timer: float = 0.0
var _current_twitch_rot: Vector3 = Vector3.ZERO

var _visual_root: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _arm_l_pivot: Node3D
var _arm_r_pivot: Node3D
var _leg_l_pivot: Node3D
var _leg_r_pivot: Node3D
var _base_torso_y: float = 0.95


func _ready() -> void:
	add_to_group("simulacrum_npc")
	_spawn_origin = global_position
	_wander_target = _spawn_origin
	_cache_rig_nodes()


func _cache_rig_nodes() -> void:
	_visual_root = get_node_or_null("VisualRoot")
	if _visual_root != null:
		_torso_pivot = _visual_root.get_node_or_null("TorsoPivot")
		if _torso_pivot != null:
			_base_torso_y = _torso_pivot.position.y
			_head_pivot = _torso_pivot.get_node_or_null("HeadPivot")
			_arm_l_pivot = _torso_pivot.get_node_or_null("ArmLPivot")
			_arm_r_pivot = _torso_pivot.get_node_or_null("ArmRPivot")
		_leg_l_pivot = _visual_root.get_node_or_null("LegLPivot")
		_leg_r_pivot = _visual_root.get_node_or_null("LegRPivot")


func _process(delta: float) -> void:
	if _visual_root == null:
		_cache_rig_nodes()
	if is_studio_preview:
		_update_procedural_animation(delta, anim_style == "walk_cycle" or anim_style == "limp_shamble")


func _physics_process(delta: float) -> void:
	if is_studio_preview:
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta

	var wish_vel := Vector3.ZERO
	var player := get_tree().get_first_node_in_group("player") as Node3D

	match behavior_mode:
		"chase_player":
			if player != null:
				var to_player := player.global_position - global_position
				var dist := to_player.length()
				if dist <= detection_range and dist > 1.15:
					var dir := Vector3(to_player.x, 0.0, to_player.z).normalized()
					wish_vel = dir * walk_speed
					_face_direction(dir, delta * 6.0)
		"wander":
			var to_target := _wander_target - global_position
			to_target.y = 0.0
			if to_target.length() < 0.45:
				_wander_wait_timer -= delta
				if _wander_wait_timer <= 0.0:
					_wander_wait_timer = randf_range(1.5, 3.8)
					var angle := randf() * TAU
					var rad := randf_range(1.0, maxf(1.2, wander_radius))
					_wander_target = _spawn_origin + Vector3(cos(angle) * rad, 0.0, sin(angle) * rad)
			else:
				var dir := to_target.normalized()
				wish_vel = dir * (walk_speed * 0.75)
				_face_direction(dir, delta * 4.5)
		"friendly_static":
			if player != null and global_position.distance_to(player.global_position) <= detection_range * 0.65:
				var dir := player.global_position - global_position
				dir.y = 0.0
				if dir.length_squared() > 0.01:
					_face_direction(dir.normalized(), delta * 4.0)
		_:
			pass

	velocity.x = move_toward(velocity.x, wish_vel.x, 8.0 * delta)
	velocity.z = move_toward(velocity.z, wish_vel.z, 8.0 * delta)
	move_and_slide()

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	_update_procedural_animation(delta, horiz_speed > 0.15)


func _face_direction(dir: Vector3, turn_step: float) -> void:
	var target_yaw := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_step, 0.0, 1.0))


func _update_procedural_animation(delta: float, is_moving: bool) -> void:
	if _visual_root == null:
		return

	_anim_time += delta * maxf(0.1, anim_speed)
	var active_style := anim_style
	if is_moving and (active_style == "idle_breathe" or active_style == "eerie_twitch"):
		active_style = "limp_shamble" if behavior_mode == "chase_player" else "walk_cycle"

	if active_style == "none":
		_reset_pose(delta)
		return

	# Subtle eerie Silent Hill head twitching
	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		if active_style == "eerie_twitch" or head_twitch_intensity > 0.45:
			_twitch_timer = randf_range(0.08, 0.35)
			_current_twitch_rot = Vector3(
				randf_range(-0.35, 0.35) * head_twitch_intensity,
				randf_range(-0.65, 0.65) * head_twitch_intensity,
				randf_range(-0.55, 0.55) * head_twitch_intensity
			)
		else:
			_twitch_timer = randf_range(0.6, 1.8)
			_current_twitch_rot = Vector3.ZERO

	match active_style:
		"idle_breathe":
			var breathe := sin(_anim_time * 2.2)
			if _torso_pivot != null:
				_torso_pivot.position.y = _base_torso_y + breathe * 0.02
				_torso_pivot.rotation = Vector3(breathe * 0.03, 0.0, 0.0)
			if _arm_l_pivot != null:
				_arm_l_pivot.rotation = Vector3(breathe * 0.04, 0.0, 0.04)
			if _arm_r_pivot != null:
				_arm_r_pivot.rotation = Vector3(-breathe * 0.04, 0.0, -0.04)
			if _leg_l_pivot != null:
				_leg_l_pivot.rotation = Vector3.ZERO
			if _leg_r_pivot != null:
				_leg_r_pivot.rotation = Vector3.ZERO
			if _head_pivot != null:
				_head_pivot.rotation = _head_pivot.rotation.lerp(_current_twitch_rot, delta * 10.0)

		"eerie_twitch":
			var sway := sin(_anim_time * 3.1) * 0.08
			if _torso_pivot != null:
				_torso_pivot.position.y = _base_torso_y + sin(_anim_time * 4.5) * 0.015
				_torso_pivot.rotation = Vector3(0.08 + sway * 0.5, sway, sin(_anim_time * 2.3) * 0.07)
			if _head_pivot != null:
				_head_pivot.rotation = _current_twitch_rot + Vector3(sin(_anim_time * 14.0) * 0.08 * head_twitch_intensity, 0.0, 0.0)
			if _arm_l_pivot != null:
				_arm_l_pivot.rotation = Vector3(-0.25 + sway, 0.0, 0.12)
			if _arm_r_pivot != null:
				_arm_r_pivot.rotation = Vector3(-0.15 - sway, 0.0, -0.12)

		"walk_cycle":
			var phase := _anim_time * 5.2
			var swing := sin(phase) * 0.55
			if _torso_pivot != null:
				_torso_pivot.position.y = _base_torso_y + absf(cos(phase)) * 0.035
				_torso_pivot.rotation = Vector3(0.04, sin(phase) * 0.06, 0.0)
			if _leg_l_pivot != null:
				_leg_l_pivot.rotation = Vector3(swing, 0.0, 0.0)
			if _leg_r_pivot != null:
				_leg_r_pivot.rotation = Vector3(-swing, 0.0, 0.0)
			if _arm_l_pivot != null:
				_arm_l_pivot.rotation = Vector3(-swing * 0.75, 0.0, 0.05)
			if _arm_r_pivot != null:
				_arm_r_pivot.rotation = Vector3(swing * 0.75, 0.0, -0.05)
			if _head_pivot != null:
				_head_pivot.rotation = _head_pivot.rotation.lerp(_current_twitch_rot, delta * 8.0)

		"limp_shamble":
			var phase := _anim_time * 4.2
			var limp := sin(phase)
			if _torso_pivot != null:
				_torso_pivot.position.y = _base_torso_y + maxf(0.0, limp) * 0.06
				_torso_pivot.rotation = Vector3(0.22 + limp * 0.08, limp * 0.12, 0.14 + limp * 0.10)
			if _leg_l_pivot != null:
				_leg_l_pivot.rotation = Vector3(limp * 0.65, 0.0, 0.0)
			if _leg_r_pivot != null:
				_leg_r_pivot.rotation = Vector3(minf(0.15, -limp * 0.35), 0.0, -0.06)
			if _arm_l_pivot != null:
				_arm_l_pivot.rotation = Vector3(-0.65 + limp * 0.25, 0.0, 0.1)
			if _arm_r_pivot != null:
				_arm_r_pivot.rotation = Vector3(-0.35 - limp * 0.2, 0.0, -0.15)
			if _head_pivot != null:
				_head_pivot.rotation = _current_twitch_rot + Vector3(0.15, 0.0, -0.22)

		_:
			# Also animate non-humanoid multi-part creatures with subtle breathing/bobbing
			_visual_root.position.y = sin(_anim_time * 2.5) * 0.03


func _reset_pose(delta: float) -> void:
	if _torso_pivot != null:
		_torso_pivot.position.y = lerpf(_torso_pivot.position.y, _base_torso_y, delta * 8.0)
		_torso_pivot.rotation = _torso_pivot.rotation.lerp(Vector3.ZERO, delta * 8.0)
	for piv in [_head_pivot, _arm_l_pivot, _arm_r_pivot, _leg_l_pivot, _leg_r_pivot]:
		if piv != null:
			piv.rotation = piv.rotation.lerp(Vector3.ZERO, delta * 8.0)


func get_interaction_prompt_text() -> String:
	if not interactable:
		return ""
	return "%s (%s)" % [interact_prompt, npc_display_name]


func advance_dialogue() -> String:
	if not interactable or dialogue_lines.is_empty():
		return ""
	_dialogue_index = (_dialogue_index + 1) % dialogue_lines.size()
	return "%s: \"%s\"" % [npc_display_name, dialogue_lines[_dialogue_index]]
