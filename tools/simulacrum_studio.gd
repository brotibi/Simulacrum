extends Control

const SimulacrumBuilder = preload("res://scripts/simulacrum_builder.gd")

const TEXTURE_MODES: Array[String] = [
	"procedural_concrete",
	"procedural_rust",
	"procedural_bricks",
	"procedural_tiles",
	"procedural_checker",
	"procedural_grate",
	"custom_image",
	"none"
]

const SHAPE_MODES: Array[String] = [
	"box",
	"cylinder",
	"sphere",
	"prism",
	"plane",
	"custom_model"
]

const SKYBOX_MODES: Array[String] = [
	"procedural_sky",
	"solid_color",
	"custom_panorama"
]

const ROOM_SURFACE_TARGETS: Array[String] = [
	"floor_material",
	"ceiling_material",
	"wall_material"
]

const ROOM_SURFACE_LABELS: Array[String] = [
	"Floor Surface",
	"Ceiling Surface",
	"Walls Surface"
]

const SHADER_PREVIEW_ENVS: Array[String] = [
	"Sphere + Box + Floor Showcase",
	"Current Edited Object",
	"Current Edited Room",
	"Current Edited NPC"
]

const NPC_ARCHETYPES: Array[String] = [
	"humanoid",
	"custom_parts",
	"custom_model"
]

const NPC_BEHAVIOR_MODES: Array[String] = [
	"idle",
	"wander",
	"chase_player",
	"friendly_static"
]

const NPC_ANIM_STYLES: Array[String] = [
	"idle_breathe",
	"eerie_twitch",
	"walk_cycle",
	"limp_shamble",
	"none"
]

const NPC_MAT_SLOTS: Array[String] = [
	"head_material",
	"torso_material",
	"limbs_material"
]

const NPC_MAT_SLOT_LABELS: Array[String] = [
	"Head / Face Material",
	"Torso / Coat Material",
	"Legs / Limbs Material"
]

enum Mode { OBJECT_EDITOR, ROOM_EDITOR, SHADER_EDITOR, NPC_EDITOR }

var current_mode: Mode = Mode.OBJECT_EDITOR
var object_cfg: Dictionary = {}
var selected_part_idx: int = 0

var npc_cfg: Dictionary = {}
var selected_npc_part_idx: int = 0
var selected_npc_mat_slot: String = "torso_material"

var room_cfg: Dictionary = {}
var room_selection_kind: String = "item" # "item" or "npc"
var selected_item_idx: int = -1
var selected_room_npc_idx: int = -1
var selected_light_idx: int = 0
var room_surface_target: String = "floor_material" # floor_material, wall_material, ceiling_material

# Shader Editor state
var current_shader_name: String = "ps1_surface"
var shader_preview_env_idx: int = 0
var shader_preview_tex_mode: String = "procedural_rust"
var shader_preview_tint: Color = Color(0.85, 0.82, 0.78)
var shader_live_compile: bool = true
var _live_shader: Shader
var _live_shader_mat: ShaderMaterial
var _saved_post_shader: Shader

var _updating_ui: bool = false

# 3D Preview state
var vp_container: SubViewportContainer
var preview_subviewport: SubViewport
var preview_root_3d: Node3D
var preview_content_holder: Node3D
var preview_camera: Camera3D
var preview_key_light: DirectionalLight3D
var preview_post_rect: ColorRect
var preview_selection_box: MeshInstance3D

# 3D Translation Vector Arrows Gizmo (X = Red, Y = Green, Z = Blue)
var gizmo_root: Node3D
var _gizmo_axis_mats: Dictionary = {}
var _hovered_gizmo_axis: int = -1 # -1 none, 0 X, 1 Y, 2 Z
var _dragging_gizmo_axis: int = -1
var _gizmo_drag_start_pos: Vector3 = Vector3.ZERO
var _gizmo_drag_start_param: float = 0.0

var _cam_target: Vector3 = Vector3(0.0, 0.8, 0.0)
var _cam_yaw: float = -0.5
var _cam_pitch: float = -0.35
var _cam_distance: float = 4.2
var _orbit_dragging: bool = false
var _pan_dragging: bool = false
var _turntable_enabled: bool = false

# UI References
var status_label: Label
var hint_lbl: Label
var mode_btn_object: Button
var mode_btn_room: Button
var mode_btn_shader: Button
var mode_btn_npc: Button

var left_object_panel: VBoxContainer
var left_room_panel: VBoxContainer
var left_shader_panel: VBoxContainer
var left_npc_panel: VBoxContainer
var right_panel_bg: PanelContainer
var right_object_panel: VBoxContainer
var right_room_panel: VBoxContainer
var right_npc_panel: VBoxContainer
var shader_code_panel: PanelContainer

# Shader Editor UI controls
var shader_saved_dropdown: OptionButton
var shader_name_edit: LineEdit
var shader_env_option: OptionButton
var shader_tex_option: OptionButton
var shader_tint_picker: ColorPickerButton
var shader_live_chk: CheckBox
var shader_type_label: Label
var shader_code_edit: CodeEdit
var obj_mat_shader_option: OptionButton
var room_surf_shader_option: OptionButton

# Object UI controls
var obj_saved_dropdown: OptionButton
var obj_name_edit: LineEdit
var obj_parts_list: ItemList
var part_name_edit: LineEdit
var part_shape_option: OptionButton
var part_model_path_edit: LineEdit
var part_size_x: SpinBox
var part_size_y: SpinBox
var part_size_z: SpinBox
var part_subdiv_spin: SpinBox
var part_pos_x: SpinBox
var part_pos_y: SpinBox
var part_pos_z: SpinBox
var part_rot_x: SpinBox
var part_rot_y: SpinBox
var part_rot_z: SpinBox
var part_collision_chk: CheckBox

var obj_mat_color: ColorPickerButton
var obj_mat_tex_option: OptionButton
var obj_mat_custom_tex_edit: LineEdit
var obj_mat_uv_x: SpinBox
var obj_mat_uv_y: SpinBox
var obj_mat_snap_chk: CheckBox
var obj_mat_snap_x: SpinBox
var obj_mat_snap_y: SpinBox
var obj_mat_affine_slider: HSlider
var obj_mat_dark_start: SpinBox
var obj_mat_dark_end: SpinBox

var obj_light_chk: CheckBox
var obj_light_color: ColorPickerButton
var obj_light_energy: SpinBox
var obj_light_range: SpinBox

# Room UI controls
var room_saved_dropdown: OptionButton
var room_name_edit: LineEdit
var room_dim_w: SpinBox
var room_dim_h: SpinBox
var room_dim_d: SpinBox
var room_floor_chk: CheckBox
var room_ceil_chk: CheckBox
var room_wall_n_chk: CheckBox
var room_wall_s_chk: CheckBox
var room_wall_e_chk: CheckBox
var room_wall_w_chk: CheckBox
var room_floor_thick_spin: SpinBox
var room_floor_y_spin: SpinBox
var room_floor_subdiv_spin: SpinBox
var room_ceil_thick_spin: SpinBox
var room_ceil_y_spin: SpinBox
var room_ceil_subdiv_spin: SpinBox

var room_sky_mode_option: OptionButton
var room_sky_top_color: ColorPickerButton
var room_sky_horizon_color: ColorPickerButton
var room_sky_ground_color: ColorPickerButton
var room_sky_energy_spin: SpinBox
var room_sky_pano_edit: LineEdit

var room_fog_chk: CheckBox
var room_fog_color: ColorPickerButton
var room_fog_density: SpinBox
var room_surface_selector: OptionButton
var room_surf_color: ColorPickerButton
var room_surf_tex_option: OptionButton
var room_surf_custom_tex_edit: LineEdit
var room_surf_uv_x: SpinBox
var room_surf_uv_y: SpinBox
var room_surf_snap_chk: CheckBox
var room_surf_affine: HSlider
var room_surf_dark_start: SpinBox
var room_surf_dark_end: SpinBox

var room_catalog_option: OptionButton
var room_items_list: ItemList
var room_npc_catalog_option: OptionButton
var room_npcs_list: ItemList
var item_inst_name_edit: LineEdit
var item_pos_x: SpinBox
var item_pos_y: SpinBox
var item_pos_z: SpinBox
var item_rot_y: SpinBox
var item_scale_spin: SpinBox

# NPC Creator UI controls
var npc_saved_dropdown: OptionButton
var npc_id_edit: LineEdit
var npc_display_name_edit: LineEdit
var npc_archetype_option: OptionButton
var npc_model_path_edit: LineEdit

var npc_humanoid_box: VBoxContainer
var npc_height_spin: SpinBox
var npc_subdiv_spin: SpinBox
var npc_head_sz_spins: Array[SpinBox] = []
var npc_torso_sz_spins: Array[SpinBox] = []
var npc_arm_sz_spins: Array[SpinBox] = []
var npc_leg_sz_spins: Array[SpinBox] = []

var npc_custom_parts_box: VBoxContainer
var npc_parts_list: ItemList
var npc_part_name_edit: LineEdit
var npc_part_shape_option: OptionButton
var npc_part_sz_spins: Array[SpinBox] = []
var npc_part_pos_spins: Array[SpinBox] = []
var npc_part_rot_spins: Array[SpinBox] = []

var npc_mat_slot_option: OptionButton
var npc_mat_shader_option: OptionButton
var npc_mat_color: ColorPickerButton
var npc_mat_tex_option: OptionButton
var npc_mat_custom_tex_edit: LineEdit
var npc_mat_uv_spins: Array[SpinBox] = []
var npc_mat_snap_chk: CheckBox
var npc_mat_affine_slider: HSlider

var npc_behavior_option: OptionButton
var npc_speed_spin: SpinBox
var npc_detect_spin: SpinBox
var npc_wander_spin: SpinBox
var npc_anim_option: OptionButton
var npc_anim_speed_spin: SpinBox
var npc_twitch_slider: HSlider
var npc_interact_chk: CheckBox
var npc_prompt_edit: LineEdit
var npc_dialogue_edit: TextEdit

var room_lights_list: ItemList
var rlight_pos_x: SpinBox
var rlight_pos_y: SpinBox
var rlight_pos_z: SpinBox
var rlight_color: ColorPickerButton
var rlight_energy: SpinBox
var rlight_range: SpinBox


func _ready() -> void:
	# Override project.godot's 426x240 integer viewport scaling so the studio UI gets full window pixels
	var root_win := get_tree().root
	root_win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root_win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root_win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	DisplayServer.window_set_size(Vector2i(1480, 880))
	root_win.content_scale_size = Vector2i(0, 0)

	SimulacrumBuilder.ensure_starter_presets()
	object_cfg = SimulacrumBuilder.load_object_json("rusty_crate")
	if object_cfg.is_empty():
		object_cfg = SimulacrumBuilder.default_object_config("rusty_crate")

	npc_cfg = SimulacrumBuilder.load_npc_json("fog_wanderer")
	if npc_cfg.is_empty():
		npc_cfg = SimulacrumBuilder.default_npc_config("fog_wanderer")

	room_cfg = SimulacrumBuilder.load_room_json("silent_corridor")
	if room_cfg.is_empty():
		room_cfg = SimulacrumBuilder.default_room_config("silent_corridor")
	if not room_cfg.has("npcs"):
		room_cfg["npcs"] = []
	if not room_cfg.get("items", []).is_empty():
		selected_item_idx = 0

	_live_shader = Shader.new()
	_live_shader_mat = ShaderMaterial.new()
	_live_shader_mat.shader = _live_shader

	_build_ui()
	_refresh_saved_lists()
	_load_shader_into_editor("ps1_surface")
	_switch_mode(Mode.OBJECT_EDITOR)


func _process(delta: float) -> void:
	if _turntable_enabled and (current_mode == Mode.OBJECT_EDITOR or current_mode == Mode.SHADER_EDITOR or current_mode == Mode.NPC_EDITOR) and not _orbit_dragging:
		_cam_yaw += delta * 0.65
		_update_camera_transform()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.12, 0.14, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 10)
	outer_margin.add_theme_constant_override("margin_right", 10)
	outer_margin.add_theme_constant_override("margin_top", 8)
	outer_margin.add_theme_constant_override("margin_bottom", 8)
	add_child(outer_margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_theme_constant_override("separation", 6)
	outer_margin.add_child(main_vbox)

	# Top Toolbar
	var top_bar := PanelContainer.new()
	main_vbox.add_child(top_bar)
	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_hbox)

	var title_lbl := Label.new()
	title_lbl.text = " SIMULACRUM STUDIO "
	title_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.55))
	top_hbox.add_child(title_lbl)

	mode_btn_object = Button.new()
	mode_btn_object.text = "1. Object Editor"
	mode_btn_object.toggle_mode = true
	mode_btn_object.pressed.connect(func(): _switch_mode(Mode.OBJECT_EDITOR))
	top_hbox.add_child(mode_btn_object)

	mode_btn_room = Button.new()
	mode_btn_room.text = "2. Room Editor"
	mode_btn_room.toggle_mode = true
	mode_btn_room.pressed.connect(func(): _switch_mode(Mode.ROOM_EDITOR))
	top_hbox.add_child(mode_btn_room)

	mode_btn_shader = Button.new()
	mode_btn_shader.text = "3. Shader Editor"
	mode_btn_shader.toggle_mode = true
	mode_btn_shader.pressed.connect(func(): _switch_mode(Mode.SHADER_EDITOR))
	top_hbox.add_child(mode_btn_shader)

	mode_btn_npc = Button.new()
	mode_btn_npc.text = "4. NPC Creator"
	mode_btn_npc.toggle_mode = true
	mode_btn_npc.pressed.connect(func(): _switch_mode(Mode.NPC_EDITOR))
	top_hbox.add_child(mode_btn_npc)

	var sep := VSeparator.new()
	top_hbox.add_child(sep)

	var dither_toggle := CheckButton.new()
	dither_toggle.text = "PS1 15-Bit Dither"
	dither_toggle.button_pressed = true
	dither_toggle.toggled.connect(func(on: bool):
		if preview_post_rect != null:
			preview_post_rect.visible = on
	)
	top_hbox.add_child(dither_toggle)

	var turntable_toggle := CheckButton.new()
	turntable_toggle.text = "Turntable"
	turntable_toggle.toggled.connect(func(on: bool): _turntable_enabled = on)
	top_hbox.add_child(turntable_toggle)

	var reset_cam_btn := Button.new()
	reset_cam_btn.text = "Reset Camera"
	reset_cam_btn.pressed.connect(_reset_camera_for_mode)
	top_hbox.add_child(reset_cam_btn)

	status_label = Label.new()
	status_label.text = "Ready."
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.add_theme_color_override("font_color", Color(0.65, 0.85, 0.70))
	top_hbox.add_child(status_label)

	# Main 3-Column Workspace
	var body_hbox := HBoxContainer.new()
	body_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 10)
	main_vbox.add_child(body_hbox)

	# Left Column (Scrollable with interior padding so controls are never clipped)
	var left_panel_bg := PanelContainer.new()
	left_panel_bg.custom_minimum_size = Vector2(360, 0)
	left_panel_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_child(left_panel_bg)

	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel_bg.add_child(left_scroll)

	var left_margin := MarginContainer.new()
	left_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_margin.add_theme_constant_override("margin_left", 10)
	left_margin.add_theme_constant_override("margin_right", 14)
	left_margin.add_theme_constant_override("margin_top", 8)
	left_margin.add_theme_constant_override("margin_bottom", 12)
	left_scroll.add_child(left_margin)

	var left_holder := VBoxContainer.new()
	left_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_margin.add_child(left_holder)

	left_object_panel = VBoxContainer.new()
	left_object_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_object_panel.add_theme_constant_override("separation", 6)
	left_holder.add_child(left_object_panel)
	_build_left_object_panel()

	left_room_panel = VBoxContainer.new()
	left_room_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_room_panel.add_theme_constant_override("separation", 6)
	left_holder.add_child(left_room_panel)
	_build_left_room_panel()

	left_shader_panel = VBoxContainer.new()
	left_shader_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_shader_panel.add_theme_constant_override("separation", 6)
	left_holder.add_child(left_shader_panel)
	_build_left_shader_panel()

	left_npc_panel = VBoxContainer.new()
	left_npc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_npc_panel.add_theme_constant_override("separation", 6)
	left_holder.add_child(left_npc_panel)
	_build_left_npc_panel()

	# Center 3D Preview Viewport
	var center_vbox := VBoxContainer.new()
	center_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_child(center_vbox)

	vp_container = SubViewportContainer.new()
	vp_container.stretch = true
	vp_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_container.gui_input.connect(_on_preview_gui_input)
	center_vbox.add_child(vp_container)

	preview_subviewport = SubViewport.new()
	preview_subviewport.size = Vector2i(426, 240)
	preview_subviewport.handle_input_locally = false
	preview_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(preview_subviewport)

	_setup_preview_3d_scene()

	hint_lbl = Label.new()
	hint_lbl.text = "Room Editor: Drag Red(X) / Green(Y) / Blue(Z) Vector Arrows to move item | Left-Click item to select | Left-Drag = Orbit | Right-Drag = Pan | Scroll = Zoom"
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.78))
	center_vbox.add_child(hint_lbl)

	# Right Column (Scrollable Inspector for Object & Room Editors)
	right_panel_bg = PanelContainer.new()
	right_panel_bg.custom_minimum_size = Vector2(360, 0)
	right_panel_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_child(right_panel_bg)

	var right_scroll := ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel_bg.add_child(right_scroll)

	var right_margin := MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override("margin_left", 10)
	right_margin.add_theme_constant_override("margin_right", 14)
	right_margin.add_theme_constant_override("margin_top", 8)
	right_margin.add_theme_constant_override("margin_bottom", 12)
	right_scroll.add_child(right_margin)

	var right_holder := VBoxContainer.new()
	right_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.add_child(right_holder)

	right_object_panel = VBoxContainer.new()
	right_object_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_object_panel.add_theme_constant_override("separation", 6)
	right_holder.add_child(right_object_panel)
	_build_right_object_panel()

	right_room_panel = VBoxContainer.new()
	right_room_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_room_panel.add_theme_constant_override("separation", 6)
	right_holder.add_child(right_room_panel)
	_build_right_room_panel()

	right_npc_panel = VBoxContainer.new()
	right_npc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_npc_panel.add_theme_constant_override("separation", 6)
	right_holder.add_child(right_npc_panel)
	_build_right_npc_panel()

	# Wide Shader Code Editor Panel (Shown in Mode.SHADER_EDITOR)
	shader_code_panel = PanelContainer.new()
	shader_code_panel.custom_minimum_size = Vector2(540, 0)
	shader_code_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shader_code_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shader_code_panel.visible = false
	body_hbox.add_child(shader_code_panel)
	_build_shader_code_panel()


func _setup_preview_3d_scene() -> void:
	preview_root_3d = Node3D.new()
	preview_root_3d.name = "PreviewRoot3D"
	preview_subviewport.add_child(preview_root_3d)

	preview_camera = Camera3D.new()
	preview_camera.fov = 65.0
	preview_camera.near = 0.05
	preview_camera.far = 80.0
	preview_root_3d.add_child(preview_camera)

	preview_key_light = DirectionalLight3D.new()
	preview_key_light.rotation_degrees = Vector3(-45.0, -35.0, 0.0)
	preview_key_light.light_energy = 1.15
	preview_root_3d.add_child(preview_key_light)

	# Reference floor grid for Object Editor
	var grid_mesh := MeshInstance3D.new()
	grid_mesh.name = "ObjectFloorGrid"
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.0, 8.0)
	plane.subdivide_width = 4
	plane.subdivide_depth = 4
	var grid_mat := SimulacrumBuilder.build_ps1_material({
		"albedo_color": [0.24, 0.25, 0.27, 1.0],
		"texture_mode": "procedural_tiles",
		"uv_scale": [4.0, 4.0],
		"vertex_snap_enabled": true,
		"snap_resolution": [213.0, 120.0],
		"affine_amount": 1.0,
		"vertex_darkening_start": 6.0,
		"vertex_darkening_end": 22.0
	})
	plane.material = grid_mat
	grid_mesh.mesh = plane
	preview_root_3d.add_child(grid_mesh)

	preview_content_holder = Node3D.new()
	preview_content_holder.name = "PreviewContentHolder"
	preview_root_3d.add_child(preview_content_holder)

	# Selection highlight box for selected room item
	preview_selection_box = MeshInstance3D.new()
	var sel_box := BoxMesh.new()
	sel_box.size = Vector3(1.15, 1.15, 1.15)
	var sel_mat := StandardMaterial3D.new()
	sel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sel_mat.albedo_color = Color(1.0, 0.85, 0.2, 0.16)
	sel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sel_box.material = sel_mat
	preview_selection_box.mesh = sel_box
	preview_selection_box.visible = false
	preview_root_3d.add_child(preview_selection_box)

	# Build 3D Vector Translation Arrows Gizmo (X = Red, Y = Green, Z = Blue)
	_build_3d_translation_gizmo()

	# PS1 Post-process inside preview subviewport
	var post_layer := CanvasLayer.new()
	preview_subviewport.add_child(post_layer)
	preview_post_rect = ColorRect.new()
	var post_mat := ShaderMaterial.new()
	_saved_post_shader = load(SimulacrumBuilder.PS1_POST_SHADER_PATH)
	post_mat.shader = _saved_post_shader
	post_mat.set_shader_parameter("color_levels", 32.0)
	post_mat.set_shader_parameter("dither_strength", 1.0)
	preview_post_rect.material = post_mat
	preview_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_layer.add_child(preview_post_rect)


func _build_3d_translation_gizmo() -> void:
	gizmo_root = Node3D.new()
	gizmo_root.name = "TranslationGizmo3D"
	gizmo_root.visible = false
	preview_root_3d.add_child(gizmo_root)

	# Center origin cube
	var center_mesh := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.18, 0.18, 0.18)
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.no_depth_test = true
	cmat.render_priority = 10
	cmat.albedo_color = Color(0.95, 0.95, 0.95)
	cbox.material = cmat
	center_mesh.mesh = cbox
	gizmo_root.add_child(center_mesh)

	_create_gizmo_axis_arrow(0, Vector3.RIGHT, Color(0.95, 0.22, 0.22))   # +X Red
	_create_gizmo_axis_arrow(1, Vector3.UP, Color(0.25, 0.92, 0.30))      # +Y Green
	_create_gizmo_axis_arrow(2, Vector3.BACK, Color(0.25, 0.52, 0.98))    # +Z Blue


func _create_gizmo_axis_arrow(axis_id: int, axis_dir: Vector3, base_color: Color) -> void:
	var holder := Node3D.new()
	holder.name = "Axis_%d" % axis_id
	gizmo_root.add_child(holder)

	# Orient holder so its local +Y points along axis_dir
	if axis_dir == Vector3.RIGHT:
		holder.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	elif axis_dir == Vector3.BACK:
		holder.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.render_priority = 10
	mat.albedo_color = base_color
	_gizmo_axis_mats[axis_id] = {
		"material": mat,
		"base_color": base_color
	}

	var shaft_mesh_inst := MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.045
	shaft.bottom_radius = 0.045
	shaft.height = 1.2
	shaft.radial_segments = 10
	shaft.material = mat
	shaft_mesh_inst.mesh = shaft
	shaft_mesh_inst.position = Vector3(0.0, 0.6, 0.0)
	holder.add_child(shaft_mesh_inst)

	var tip_mesh_inst := MeshInstance3D.new()
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.14
	tip.height = 0.38
	tip.radial_segments = 12
	tip.material = mat
	tip_mesh_inst.mesh = tip
	tip_mesh_inst.position = Vector3(0.0, 1.35, 0.0)
	holder.add_child(tip_mesh_inst)


func _set_gizmo_highlight(active_axis: int) -> void:
	for axis_id in _gizmo_axis_mats.keys():
		var entry: Dictionary = _gizmo_axis_mats[axis_id]
		var mat: StandardMaterial3D = entry["material"]
		var base_col: Color = entry["base_color"]
		if axis_id == active_axis:
			mat.albedo_color = Color(1.0, 0.95, 0.35) # Bright yellow highlight when hovered/dragged
		else:
			mat.albedo_color = base_col


func _get_viewport_local_pos(local_pos: Vector2) -> Vector2:
	if vp_container == null or preview_subviewport == null:
		return local_pos
	var c_size := vp_container.size
	if c_size.x <= 1.0 or c_size.y <= 1.0:
		return local_pos
	return Vector2(
		local_pos.x * float(preview_subviewport.size.x) / c_size.x,
		local_pos.y * float(preview_subviewport.size.y) / c_size.y
	)


func _point_to_segment_dist_2d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	var proj := a + ab * t
	return p.distance_to(proj)


func _pick_gizmo_axis_at_screen_pos(screen_pos: Vector2) -> int:
	if gizmo_root == null or not gizmo_root.visible or preview_camera == null or vp_container == null:
		return -1

	var origin_3d := gizmo_root.global_position
	if preview_camera.is_position_behind(origin_3d):
		return -1

	var vp_pos := _get_viewport_local_pos(screen_pos)
	var origin_2d := preview_camera.unproject_position(origin_3d)

	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var arrow_len := 1.55 * gizmo_root.scale.x
	var best_axis := -1
	var best_dist := 14.0 # Hit threshold in subviewport pixels (426x240)

	for axis_id in 3:
		var tip_3d := origin_3d + axes[axis_id] * arrow_len
		if preview_camera.is_position_behind(tip_3d):
			continue
		var tip_2d := preview_camera.unproject_position(tip_3d)
		var d := _point_to_segment_dist_2d(vp_pos, origin_2d, tip_2d)
		if d < best_dist:
			best_dist = d
			best_axis = axis_id

	return best_axis


func _ray_closest_axis_param(ray_origin: Vector3, ray_dir: Vector3, axis_origin: Vector3, axis_dir: Vector3) -> float:
	# Closest point parameter s along P(s) = axis_origin + s * axis_dir to ray R(t) = ray_origin + t * ray_dir
	var w0 := ray_origin - axis_origin
	var a := ray_dir.dot(ray_dir)
	var b := ray_dir.dot(axis_dir)
	var c := axis_dir.dot(axis_dir)
	var d := ray_dir.dot(w0)
	var e := axis_dir.dot(w0)
	var denom := a * c - b * b
	if absf(denom) < 0.00001:
		return 0.0
	return (a * e - b * d) / denom


func _get_axis_param_at_screen_pos(screen_pos: Vector2, axis_origin: Vector3, axis_id: int) -> float:
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var axis_dir := axes[axis_id]
	var vp_pos := _get_viewport_local_pos(screen_pos)
	var ray_origin := preview_camera.project_ray_origin(vp_pos)
	var ray_dir := preview_camera.project_ray_normal(vp_pos)
	return _ray_closest_axis_param(ray_origin, ray_dir, axis_origin, axis_dir)


func _get_selected_room_entity_dict() -> Dictionary:
	if room_selection_kind == "npc":
		var npcs: Array = room_cfg.get("npcs", [])
		if selected_room_npc_idx >= 0 and selected_room_npc_idx < npcs.size():
			return npcs[selected_room_npc_idx]
	else:
		var items: Array = room_cfg.get("items", [])
		if selected_item_idx >= 0 and selected_item_idx < items.size():
			return items[selected_item_idx]
	return {}


func _try_select_room_item_at_screen_pos(screen_pos: Vector2) -> bool:
	if current_mode != Mode.ROOM_EDITOR or preview_camera == null:
		return false
	var items: Array = room_cfg.get("items", [])
	var npcs: Array = room_cfg.get("npcs", [])
	if items.is_empty() and npcs.is_empty():
		return false

	var vp_pos := _get_viewport_local_pos(screen_pos)
	var ray_origin := preview_camera.project_ray_origin(vp_pos)
	var ray_dir := preview_camera.project_ray_normal(vp_pos)

	var best_kind := ""
	var best_idx := -1
	var best_t := 99999.0

	for idx in items.size():
		var it: Dictionary = items[idx]
		var pos_arr: Array = it.get("position", [0.0, 0.0, 0.0])
		var center := Vector3(float(pos_arr[0]), float(pos_arr[1]) + 0.6, float(pos_arr[2]))
		var oc := center - ray_origin
		var t := oc.dot(ray_dir)
		if t <= 0.0:
			continue
		var closest_pt := ray_origin + ray_dir * t
		var dist := closest_pt.distance_to(center)
		if dist < 0.85 and t < best_t:
			best_t = t
			best_kind = "item"
			best_idx = idx

	for idx in npcs.size():
		var npc_it: Dictionary = npcs[idx]
		var pos_arr: Array = npc_it.get("position", [0.0, 0.0, 0.0])
		var center := Vector3(float(pos_arr[0]), float(pos_arr[1]) + 0.85, float(pos_arr[2]))
		var oc := center - ray_origin
		var t := oc.dot(ray_dir)
		if t <= 0.0:
			continue
		var closest_pt := ray_origin + ray_dir * t
		var dist := closest_pt.distance_to(center)
		if dist < 0.85 and t < best_t:
			best_t = t
			best_kind = "npc"
			best_idx = idx

	if best_idx >= 0:
		room_selection_kind = best_kind
		if best_kind == "npc":
			selected_room_npc_idx = best_idx
			if room_items_list != null:
				room_items_list.deselect_all()
		else:
			selected_item_idx = best_idx
			if room_npcs_list != null:
				room_npcs_list.deselect_all()
		_refresh_room_items_list()
		_refresh_room_npcs_list()
		_populate_room_item_inspector()
		_update_room_selection_highlight()
		return true
	return false


func _build_left_object_panel() -> void:
	_add_header(left_object_panel, "OBJECT LIBRARY")

	var load_row := HBoxContainer.new()
	left_object_panel.add_child(load_row)
	obj_saved_dropdown = OptionButton.new()
	obj_saved_dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obj_saved_dropdown.clip_text = true
	load_row.add_child(obj_saved_dropdown)

	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_selected_object)
	load_row.add_child(load_btn)

	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.pressed.connect(_on_new_object)
	load_row.add_child(new_btn)

	obj_name_edit = _add_labeled_line_edit(left_object_panel, "Object Name:", "rusty_crate", func(v: String):
		object_cfg["name"] = v
	)

	var save_btn := Button.new()
	save_btn.text = "Save Object (.json + .tscn)"
	save_btn.pressed.connect(_on_save_object)
	left_object_panel.add_child(save_btn)

	_add_header(left_object_panel, "MESH PARTS (COMPOSITE)")
	obj_parts_list = ItemList.new()
	obj_parts_list.custom_minimum_size = Vector2(0, 100)
	obj_parts_list.item_selected.connect(func(idx: int):
		selected_part_idx = idx
		_populate_object_ui()
	)
	left_object_panel.add_child(obj_parts_list)

	var part_btns := HBoxContainer.new()
	left_object_panel.add_child(part_btns)
	var add_part_btn := Button.new()
	add_part_btn.text = "+ Add Part"
	add_part_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_part_btn.pressed.connect(_on_add_object_part)
	part_btns.add_child(add_part_btn)

	var dup_part_btn := Button.new()
	dup_part_btn.text = "Duplicate"
	dup_part_btn.pressed.connect(_on_duplicate_object_part)
	part_btns.add_child(dup_part_btn)

	var del_part_btn := Button.new()
	del_part_btn.text = "Remove"
	del_part_btn.pressed.connect(_on_remove_object_part)
	part_btns.add_child(del_part_btn)

	_add_header(left_object_panel, "SELECTED PART GEOMETRY")
	part_name_edit = _add_labeled_line_edit(left_object_panel, "Part Name:", "BaseMesh", func(v: String):
		if _updating_ui: return
		_current_part()["name"] = v
		_refresh_parts_list_labels()
		_rebuild_preview()
	)

	part_shape_option = _add_labeled_option(left_object_panel, "Shape:", SHAPE_MODES, func(idx: int):
		if _updating_ui: return
		_current_part()["shape"] = SHAPE_MODES[idx]
		_rebuild_preview()
	)

	part_model_path_edit = _add_labeled_line_edit(left_object_panel, "Model (res://):", "", func(v: String):
		if _updating_ui: return
		_current_part()["model_path"] = v
		_rebuild_preview()
	)

	var sz_spins := _add_vec3_spins(left_object_panel, "Size (X, Y, Z):", 0.05, 20.0, 0.05, Vector3.ONE, func(v: Vector3):
		if _updating_ui: return
		_current_part()["size"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	part_size_x = sz_spins[0]
	part_size_y = sz_spins[1]
	part_size_z = sz_spins[2]

	part_subdiv_spin = _add_labeled_spin(left_object_panel, "PS1 Subdivisions:", 0, 12, 1, 2, func(v: float):
		if _updating_ui: return
		_current_part()["subdivide"] = int(v)
		_rebuild_preview()
	)

	var pos_spins := _add_vec3_spins(left_object_panel, "Offset (X, Y, Z):", -15.0, 15.0, 0.05, Vector3(0, 0.5, 0), func(v: Vector3):
		if _updating_ui: return
		_current_part()["position"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	part_pos_x = pos_spins[0]
	part_pos_y = pos_spins[1]
	part_pos_z = pos_spins[2]

	var rot_spins := _add_vec3_spins(left_object_panel, "Rotation (Deg):", -360.0, 360.0, 5.0, Vector3.ZERO, func(v: Vector3):
		if _updating_ui: return
		_current_part()["rotation"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	part_rot_x = rot_spins[0]
	part_rot_y = rot_spins[1]
	part_rot_z = rot_spins[2]

	part_collision_chk = _add_labeled_checkbox(left_object_panel, "Generate Collision Shape", true, func(on: bool):
		if _updating_ui: return
		_current_part()["collision"] = on
	)


func _build_right_object_panel() -> void:
	_add_header(right_object_panel, "PS1 TEXTURE & SHADER EFFECTS")

	obj_mat_shader_option = _add_labeled_option(right_object_panel, "Shader File:", ["ps1_surface"], func(idx: int):
		if _updating_ui or obj_mat_shader_option.selected < 0: return
		var s_name := obj_mat_shader_option.get_item_text(idx)
		_current_part_mat()["shader_path"] = "res://shaders/%s.gdshader" % s_name
		_rebuild_preview()
	)

	obj_mat_color = _add_labeled_color(right_object_panel, "Albedo Tint:", Color.WHITE, func(c: Color):
		if _updating_ui: return
		_current_part_mat()["albedo_color"] = [c.r, c.g, c.b, c.a]
		_rebuild_preview()
	)

	obj_mat_tex_option = _add_labeled_option(right_object_panel, "Texture Preset:", TEXTURE_MODES, func(idx: int):
		if _updating_ui: return
		_current_part_mat()["texture_mode"] = TEXTURE_MODES[idx]
		_rebuild_preview()
	)

	obj_mat_custom_tex_edit = _add_labeled_line_edit(right_object_panel, "Image Path:", "", func(v: String):
		if _updating_ui: return
		_current_part_mat()["custom_texture_path"] = v
		_rebuild_preview()
	)

	var uv_row := _add_vec2_spins(right_object_panel, "UV Tiling (X, Y):", 0.1, 32.0, 0.25, Vector2(2, 2), func(v: Vector2):
		if _updating_ui: return
		_current_part_mat()["uv_scale"] = [v.x, v.y]
		_rebuild_preview()
	)
	obj_mat_uv_x = uv_row[0]
	obj_mat_uv_y = uv_row[1]

	obj_mat_snap_chk = _add_labeled_checkbox(right_object_panel, "PS1 Vertex Snapping (Jitter)", true, func(on: bool):
		if _updating_ui: return
		_current_part_mat()["vertex_snap_enabled"] = on
		_rebuild_preview()
	)

	var snap_row := _add_vec2_spins(right_object_panel, "Jitter Grid (W, H):", 32.0, 640.0, 8.0, Vector2(213, 120), func(v: Vector2):
		if _updating_ui: return
		_current_part_mat()["snap_resolution"] = [v.x, v.y]
		_rebuild_preview()
	)
	obj_mat_snap_x = snap_row[0]
	obj_mat_snap_y = snap_row[1]

	obj_mat_affine_slider = _add_labeled_slider(right_object_panel, "Affine Warping:", 0.0, 1.0, 0.05, 1.0, func(v: float):
		if _updating_ui: return
		_current_part_mat()["affine_amount"] = v
		_rebuild_preview()
	)

	obj_mat_dark_start = _add_labeled_spin(right_object_panel, "Darkness Start:", 0.5, 40.0, 0.5, 4.0, func(v: float):
		if _updating_ui: return
		_current_part_mat()["vertex_darkening_start"] = v
		_rebuild_preview()
	)

	obj_mat_dark_end = _add_labeled_spin(right_object_panel, "Darkness End:", 1.0, 60.0, 0.5, 18.0, func(v: float):
		if _updating_ui: return
		_current_part_mat()["vertex_darkening_end"] = v
		_rebuild_preview()
	)

	_add_header(right_object_panel, "ATTACHED LIGHT EFFECT")
	obj_light_chk = _add_labeled_checkbox(right_object_panel, "Enable Attached OmniLight", false, func(on: bool):
		if _updating_ui: return
		object_cfg["light"]["enabled"] = on
		_rebuild_preview()
	)

	obj_light_color = _add_labeled_color(right_object_panel, "Light Color:", Color(0.95, 0.80, 0.55), func(c: Color):
		if _updating_ui: return
		object_cfg["light"]["color"] = [c.r, c.g, c.b]
		_rebuild_preview()
	)

	obj_light_energy = _add_labeled_spin(right_object_panel, "Light Energy:", 0.0, 8.0, 0.1, 1.2, func(v: float):
		if _updating_ui: return
		object_cfg["light"]["energy"] = v
		_rebuild_preview()
	)

	obj_light_range = _add_labeled_spin(right_object_panel, "Light Range:", 0.5, 25.0, 0.5, 6.0, func(v: float):
		if _updating_ui: return
		object_cfg["light"]["range"] = v
		_rebuild_preview()
	)


func _build_left_room_panel() -> void:
	_add_header(left_room_panel, "ROOM CONFIG & SHELL")

	var load_row := HBoxContainer.new()
	left_room_panel.add_child(load_row)
	room_saved_dropdown = OptionButton.new()
	room_saved_dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_saved_dropdown.clip_text = true
	load_row.add_child(room_saved_dropdown)

	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_selected_room)
	load_row.add_child(load_btn)

	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.pressed.connect(_on_new_room)
	load_row.add_child(new_btn)

	room_name_edit = _add_labeled_line_edit(left_room_panel, "Room Name:", "silent_corridor", func(v: String):
		room_cfg["name"] = v
	)

	var save_btn := Button.new()
	save_btn.text = "Save Room (.json + .tscn)"
	save_btn.pressed.connect(_on_save_room)
	left_room_panel.add_child(save_btn)

	var set_main_btn := Button.new()
	set_main_btn.text = "Save & Export to main.tscn"
	set_main_btn.pressed.connect(_on_save_room_as_main)
	left_room_panel.add_child(set_main_btn)

	var dim_spins := _add_vec3_spins(left_room_panel, "Room Size (W, H, D):", 2.0, 60.0, 0.5, Vector3(12, 4, 24), func(v: Vector3):
		if _updating_ui: return
		room_cfg["dimensions"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	room_dim_w = dim_spins[0]
	room_dim_h = dim_spins[1]
	room_dim_d = dim_spins[2]

	# Compact 2-column grid for floor/ceiling/wall toggles
	var wall_grid := GridContainer.new()
	wall_grid.columns = 2
	wall_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_room_panel.add_child(wall_grid)

	room_floor_chk = _add_labeled_checkbox(wall_grid, "Floor", true, func(on: bool):
		if _updating_ui: return
		room_cfg["has_floor"] = on
		_rebuild_preview()
	)
	room_ceil_chk = _add_labeled_checkbox(wall_grid, "Ceiling", true, func(on: bool):
		if _updating_ui: return
		room_cfg["has_ceiling"] = on
		_rebuild_preview()
	)
	room_wall_n_chk = _add_labeled_checkbox(wall_grid, "North Wall (-Z)", true, func(on: bool):
		if _updating_ui: return
		room_cfg["wall_north"] = on
		_rebuild_preview()
	)
	room_wall_s_chk = _add_labeled_checkbox(wall_grid, "South Wall (+Z)", true, func(on: bool):
		if _updating_ui: return
		room_cfg["wall_south"] = on
		_rebuild_preview()
	)
	room_wall_w_chk = _add_labeled_checkbox(wall_grid, "West Wall (-X)", true, func(on: bool):
		if _updating_ui: return
		room_cfg["wall_west"] = on
		_rebuild_preview()
	)
	room_wall_e_chk = _add_labeled_checkbox(wall_grid, "East Wall (+X)", true, func(on: bool):
		if _updating_ui: return
		room_cfg["wall_east"] = on
		_rebuild_preview()
	)

	_add_header(left_room_panel, "FLOOR & CEILING GEOMETRY")
	room_floor_thick_spin = _add_labeled_spin(left_room_panel, "Floor Thickness:", 0.05, 5.0, 0.05, 0.4, func(v: float):
		if _updating_ui: return
		room_cfg["floor_thickness"] = v
		_rebuild_preview()
	)
	room_floor_y_spin = _add_labeled_spin(left_room_panel, "Floor Y Offset:", -10.0, 10.0, 0.05, 0.0, func(v: float):
		if _updating_ui: return
		room_cfg["floor_y_offset"] = v
		_rebuild_preview()
	)
	room_floor_subdiv_spin = _add_labeled_spin(left_room_panel, "Floor Subdivs:", 1, 16, 1, 6, func(v: float):
		if _updating_ui: return
		room_cfg["floor_subdivide"] = int(v)
		_rebuild_preview()
	)
	room_ceil_thick_spin = _add_labeled_spin(left_room_panel, "Ceiling Thickness:", 0.05, 5.0, 0.05, 0.4, func(v: float):
		if _updating_ui: return
		room_cfg["ceiling_thickness"] = v
		_rebuild_preview()
	)
	room_ceil_y_spin = _add_labeled_spin(left_room_panel, "Ceiling Y Offset:", -10.0, 10.0, 0.05, 0.0, func(v: float):
		if _updating_ui: return
		room_cfg["ceiling_y_offset"] = v
		_rebuild_preview()
	)
	room_ceil_subdiv_spin = _add_labeled_spin(left_room_panel, "Ceiling Subdivs:", 1, 16, 1, 6, func(v: float):
		if _updating_ui: return
		room_cfg["ceiling_subdivide"] = int(v)
		_rebuild_preview()
	)

	_add_header(left_room_panel, "FLOOR, CEILING & WALL MATERIALS")
	room_surface_selector = _add_labeled_option(left_room_panel, "Edit Surface:", ROOM_SURFACE_LABELS, func(idx: int):
		room_surface_target = ROOM_SURFACE_TARGETS[idx]
		_populate_room_surface_ui()
	)

	room_surf_shader_option = _add_labeled_option(left_room_panel, "Shader File:", ["ps1_surface"], func(idx: int):
		if _updating_ui or room_surf_shader_option.selected < 0: return
		var s_name := room_surf_shader_option.get_item_text(idx)
		room_cfg[room_surface_target]["shader_path"] = "res://shaders/%s.gdshader" % s_name
		_rebuild_preview()
	)

	room_surf_color = _add_labeled_color(left_room_panel, "Surface Tint:", Color(0.4, 0.4, 0.4), func(c: Color):
		if _updating_ui: return
		room_cfg[room_surface_target]["albedo_color"] = [c.r, c.g, c.b, 1.0]
		_rebuild_preview()
	)
	room_surf_tex_option = _add_labeled_option(left_room_panel, "Texture:", TEXTURE_MODES, func(idx: int):
		if _updating_ui: return
		room_cfg[room_surface_target]["texture_mode"] = TEXTURE_MODES[idx]
		_rebuild_preview()
	)
	room_surf_custom_tex_edit = _add_labeled_line_edit(left_room_panel, "Image Path:", "", func(v: String):
		if _updating_ui: return
		room_cfg[room_surface_target]["custom_texture_path"] = v
		_rebuild_preview()
	)
	var r_uv := _add_vec2_spins(left_room_panel, "UV Scale (X, Y):", 0.5, 40.0, 0.5, Vector2(8, 12), func(v: Vector2):
		if _updating_ui: return
		room_cfg[room_surface_target]["uv_scale"] = [v.x, v.y]
		_rebuild_preview()
	)
	room_surf_uv_x = r_uv[0]
	room_surf_uv_y = r_uv[1]

	room_surf_snap_chk = _add_labeled_checkbox(left_room_panel, "PS1 Vertex Snapping (Jitter)", true, func(on: bool):
		if _updating_ui: return
		room_cfg[room_surface_target]["vertex_snap_enabled"] = on
		_rebuild_preview()
	)

	room_surf_affine = _add_labeled_slider(left_room_panel, "Affine Warping:", 0.0, 1.0, 0.05, 1.0, func(v: float):
		if _updating_ui: return
		room_cfg[room_surface_target]["affine_amount"] = v
		_rebuild_preview()
	)
	room_surf_dark_start = _add_labeled_spin(left_room_panel, "Darkness Start:", 0.5, 40.0, 0.5, 4.0, func(v: float):
		if _updating_ui: return
		room_cfg[room_surface_target]["vertex_darkening_start"] = v
		_rebuild_preview()
	)
	room_surf_dark_end = _add_labeled_spin(left_room_panel, "Darkness End:", 1.0, 60.0, 0.5, 18.0, func(v: float):
		if _updating_ui: return
		room_cfg[room_surface_target]["vertex_darkening_end"] = v
		_rebuild_preview()
	)

	_add_header(left_room_panel, "SKYBOX & SILENT HILL FOG")
	room_sky_mode_option = _add_labeled_option(left_room_panel, "Skybox Mode:", SKYBOX_MODES, func(idx: int):
		if _updating_ui: return
		_ensure_room_skybox_dict()["mode"] = SKYBOX_MODES[idx]
		_rebuild_preview()
	)
	room_sky_top_color = _add_labeled_color(left_room_panel, "Sky / BG Color:", Color(0.06, 0.07, 0.10), func(c: Color):
		if _updating_ui: return
		var sky := _ensure_room_skybox_dict()
		sky["sky_top_color"] = [c.r, c.g, c.b]
		sky["background_color"] = [c.r, c.g, c.b]
		_rebuild_preview()
	)
	room_sky_horizon_color = _add_labeled_color(left_room_panel, "Horizon Color:", Color(0.22, 0.24, 0.27), func(c: Color):
		if _updating_ui: return
		var sky := _ensure_room_skybox_dict()
		sky["sky_horizon_color"] = [c.r, c.g, c.b]
		sky["ground_horizon_color"] = [c.r, c.g, c.b]
		_rebuild_preview()
	)
	room_sky_ground_color = _add_labeled_color(left_room_panel, "Ground Color:", Color(0.05, 0.05, 0.06), func(c: Color):
		if _updating_ui: return
		_ensure_room_skybox_dict()["ground_bottom_color"] = [c.r, c.g, c.b]
		_rebuild_preview()
	)
	room_sky_energy_spin = _add_labeled_spin(left_room_panel, "Sky Energy:", 0.0, 4.0, 0.05, 0.85, func(v: float):
		if _updating_ui: return
		_ensure_room_skybox_dict()["sky_energy"] = v
		_rebuild_preview()
	)
	room_sky_pano_edit = _add_labeled_line_edit(left_room_panel, "Panorama (res://):", "", func(v: String):
		if _updating_ui: return
		_ensure_room_skybox_dict()["panorama_path"] = v
		_rebuild_preview()
	)

	room_fog_chk = _add_labeled_checkbox(left_room_panel, "Enable Depth Fog", true, func(on: bool):
		if _updating_ui: return
		room_cfg["fog_enabled"] = on
		_rebuild_preview()
	)
	room_fog_color = _add_labeled_color(left_room_panel, "Fog Color:", Color(0.14, 0.15, 0.16), func(c: Color):
		if _updating_ui: return
		room_cfg["fog_color"] = [c.r, c.g, c.b]
		_rebuild_preview()
	)
	room_fog_density = _add_labeled_spin(left_room_panel, "Fog Density:", 0.0, 0.6, 0.01, 0.14, func(v: float):
		if _updating_ui: return
		room_cfg["fog_density"] = v
		_rebuild_preview()
	)


func _build_right_room_panel() -> void:
	_add_header(right_room_panel, "PLACE & MODIFY ROOM ITEMS")

	var place_row := HBoxContainer.new()
	right_room_panel.add_child(place_row)
	room_catalog_option = OptionButton.new()
	room_catalog_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_catalog_option.clip_text = true
	place_row.add_child(room_catalog_option)

	var place_btn := Button.new()
	place_btn.text = "+ Place Object"
	place_btn.pressed.connect(_on_place_item_in_room)
	place_row.add_child(place_btn)

	room_items_list = ItemList.new()
	room_items_list.custom_minimum_size = Vector2(0, 95)
	room_items_list.item_selected.connect(func(idx: int):
		room_selection_kind = "item"
		selected_item_idx = idx
		if room_npcs_list != null:
			room_npcs_list.deselect_all()
		_populate_room_item_inspector()
		_update_room_selection_highlight()
	)
	right_room_panel.add_child(room_items_list)

	var item_btns := HBoxContainer.new()
	right_room_panel.add_child(item_btns)
	var dup_item_btn := Button.new()
	dup_item_btn.text = "Duplicate Item"
	dup_item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dup_item_btn.pressed.connect(_on_duplicate_room_item)
	item_btns.add_child(dup_item_btn)

	var del_item_btn := Button.new()
	del_item_btn.text = "Delete Item"
	del_item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del_item_btn.pressed.connect(_on_delete_room_item)
	item_btns.add_child(del_item_btn)

	_add_header(right_room_panel, "PLACE & MODIFY ROOM NPCS")
	var npc_place_row := HBoxContainer.new()
	right_room_panel.add_child(npc_place_row)
	room_npc_catalog_option = OptionButton.new()
	room_npc_catalog_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_npc_catalog_option.clip_text = true
	npc_place_row.add_child(room_npc_catalog_option)

	var place_npc_btn := Button.new()
	place_npc_btn.text = "+ Place NPC"
	place_npc_btn.pressed.connect(_on_place_npc_in_room)
	npc_place_row.add_child(place_npc_btn)

	room_npcs_list = ItemList.new()
	room_npcs_list.custom_minimum_size = Vector2(0, 85)
	room_npcs_list.item_selected.connect(func(idx: int):
		room_selection_kind = "npc"
		selected_room_npc_idx = idx
		if room_items_list != null:
			room_items_list.deselect_all()
		_populate_room_item_inspector()
		_update_room_selection_highlight()
	)
	right_room_panel.add_child(room_npcs_list)

	var npc_item_btns := HBoxContainer.new()
	right_room_panel.add_child(npc_item_btns)
	var dup_npc_btn := Button.new()
	dup_npc_btn.text = "Duplicate NPC"
	dup_npc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dup_npc_btn.pressed.connect(_on_duplicate_room_npc)
	npc_item_btns.add_child(dup_npc_btn)

	var del_npc_btn := Button.new()
	del_npc_btn.text = "Delete NPC"
	del_npc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del_npc_btn.pressed.connect(_on_delete_room_npc)
	npc_item_btns.add_child(del_npc_btn)

	_add_header(right_room_panel, "SELECTED ENTITY TRANSFORM")
	item_inst_name_edit = _add_labeled_line_edit(right_room_panel, "Instance Name:", "", func(v: String):
		if _updating_ui: return
		var target_entry := _get_selected_room_entity_dict()
		if not target_entry.is_empty():
			target_entry["instance_name"] = v
			_refresh_room_items_list()
			_refresh_room_npcs_list()
			_rebuild_preview()
	)

	var ipos := _add_vec3_spins(right_room_panel, "Position (X, Y, Z) [or Drag Arrows]:", -30.0, 30.0, 0.1, Vector3.ZERO, func(v: Vector3):
		if _updating_ui: return
		var target_entry := _get_selected_room_entity_dict()
		if not target_entry.is_empty():
			target_entry["position"] = [v.x, v.y, v.z]
			_rebuild_preview()
	)
	item_pos_x = ipos[0]
	item_pos_y = ipos[1]
	item_pos_z = ipos[2]

	item_rot_y = _add_labeled_spin(right_room_panel, "Yaw Rotation:", -360.0, 360.0, 15.0, 0.0, func(v: float):
		if _updating_ui: return
		var target_entry := _get_selected_room_entity_dict()
		if not target_entry.is_empty():
			target_entry["rotation"] = [0.0, v, 0.0]
			_rebuild_preview()
	)

	item_scale_spin = _add_labeled_spin(right_room_panel, "Uniform Scale:", 0.1, 10.0, 0.1, 1.0, func(v: float):
		if _updating_ui: return
		var target_entry := _get_selected_room_entity_dict()
		if not target_entry.is_empty():
			target_entry["scale"] = [v, v, v]
			_rebuild_preview()
	)

	_add_header(right_room_panel, "ROOM LIGHTS")
	room_lights_list = ItemList.new()
	room_lights_list.custom_minimum_size = Vector2(0, 75)
	room_lights_list.item_selected.connect(func(idx: int):
		selected_light_idx = idx
		_populate_room_light_inspector()
	)
	right_room_panel.add_child(room_lights_list)

	var l_btns := HBoxContainer.new()
	right_room_panel.add_child(l_btns)
	var add_l_btn := Button.new()
	add_l_btn.text = "+ Add Light"
	add_l_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_l_btn.pressed.connect(_on_add_room_light)
	l_btns.add_child(add_l_btn)

	var del_l_btn := Button.new()
	del_l_btn.text = "Remove Light"
	del_l_btn.pressed.connect(_on_remove_room_light)
	l_btns.add_child(del_l_btn)

	var lpos := _add_vec3_spins(right_room_panel, "Light Pos (X, Y, Z):", -30.0, 30.0, 0.25, Vector3(0, 3.4, 0), func(v: Vector3):
		if _updating_ui: return
		var lights: Array = room_cfg.get("lights", [])
		if selected_light_idx >= 0 and selected_light_idx < lights.size():
			lights[selected_light_idx]["position"] = [v.x, v.y, v.z]
			_rebuild_preview()
	)
	rlight_pos_x = lpos[0]
	rlight_pos_y = lpos[1]
	rlight_pos_z = lpos[2]

	rlight_color = _add_labeled_color(right_room_panel, "Light Color:", Color(0.85, 0.72, 0.52), func(c: Color):
		if _updating_ui: return
		var lights: Array = room_cfg.get("lights", [])
		if selected_light_idx >= 0 and selected_light_idx < lights.size():
			lights[selected_light_idx]["color"] = [c.r, c.g, c.b]
			_rebuild_preview()
	)

	rlight_energy = _add_labeled_spin(right_room_panel, "Light Energy:", 0.0, 8.0, 0.1, 1.0, func(v: float):
		if _updating_ui: return
		var lights: Array = room_cfg.get("lights", [])
		if selected_light_idx >= 0 and selected_light_idx < lights.size():
			lights[selected_light_idx]["energy"] = v
			_rebuild_preview()
	)

	rlight_range = _add_labeled_spin(right_room_panel, "Light Range:", 1.0, 30.0, 0.5, 9.0, func(v: float):
		if _updating_ui: return
		var lights: Array = room_cfg.get("lights", [])
		if selected_light_idx >= 0 and selected_light_idx < lights.size():
			lights[selected_light_idx]["range"] = v
			_rebuild_preview()
	)


func _build_left_npc_panel() -> void:
	_add_header(left_npc_panel, "NPC LIBRARY")

	var load_row := HBoxContainer.new()
	left_npc_panel.add_child(load_row)
	npc_saved_dropdown = OptionButton.new()
	npc_saved_dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	npc_saved_dropdown.clip_text = true
	load_row.add_child(npc_saved_dropdown)

	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_selected_npc)
	load_row.add_child(load_btn)

	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.pressed.connect(_on_new_npc)
	load_row.add_child(new_btn)

	npc_id_edit = _add_labeled_line_edit(left_npc_panel, "NPC File ID:", "fog_wanderer", func(v: String):
		npc_cfg["name"] = v
	)

	npc_display_name_edit = _add_labeled_line_edit(left_npc_panel, "Display Name:", "Lost Survivor", func(v: String):
		npc_cfg["display_name"] = v
	)

	var save_btn := Button.new()
	save_btn.text = "Save NPC (.json + .tscn)"
	save_btn.pressed.connect(_on_save_npc)
	left_npc_panel.add_child(save_btn)

	_add_header(left_npc_panel, "BODY ARCHETYPE")
	npc_archetype_option = _add_labeled_option(left_npc_panel, "Archetype:", NPC_ARCHETYPES, func(idx: int):
		if _updating_ui: return
		npc_cfg["archetype"] = NPC_ARCHETYPES[idx]
		_update_npc_archetype_visibility()
		_populate_npc_material_ui()
		_rebuild_preview()
	)

	npc_model_path_edit = _add_labeled_line_edit(left_npc_panel, "Model (res://):", "", func(v: String):
		if _updating_ui: return
		npc_cfg["custom_model_path"] = v
		_rebuild_preview()
	)

	# Modular PS1 Humanoid Rig Controls
	npc_humanoid_box = VBoxContainer.new()
	npc_humanoid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	npc_humanoid_box.add_theme_constant_override("separation", 5)
	left_npc_panel.add_child(npc_humanoid_box)

	_add_header(npc_humanoid_box, "HUMANOID PROPORTIONS")
	npc_height_spin = _add_labeled_spin(npc_humanoid_box, "Height Scale:", 0.4, 3.0, 0.05, 1.0, func(v: float):
		if _updating_ui: return
		_ensure_npc_humanoid()["height_scale"] = v
		_rebuild_preview()
	)
	npc_subdiv_spin = _add_labeled_spin(npc_humanoid_box, "PS1 Subdivs:", 0, 8, 1, 2, func(v: float):
		if _updating_ui: return
		_ensure_npc_humanoid()["subdivide"] = int(v)
		_rebuild_preview()
	)
	npc_head_sz_spins = _add_vec3_spins(npc_humanoid_box, "Head Size (X, Y, Z):", 0.08, 2.0, 0.02, Vector3(0.28, 0.32, 0.28), func(v: Vector3):
		if _updating_ui: return
		_ensure_npc_humanoid()["head_size"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	npc_torso_sz_spins = _add_vec3_spins(npc_humanoid_box, "Torso Size (X, Y, Z):", 0.1, 3.0, 0.02, Vector3(0.44, 0.62, 0.24), func(v: Vector3):
		if _updating_ui: return
		_ensure_npc_humanoid()["torso_size"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	npc_arm_sz_spins = _add_vec3_spins(npc_humanoid_box, "Arm Size (X, Y, Z):", 0.06, 2.5, 0.02, Vector3(0.14, 0.58, 0.14), func(v: Vector3):
		if _updating_ui: return
		_ensure_npc_humanoid()["arm_size"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	npc_leg_sz_spins = _add_vec3_spins(npc_humanoid_box, "Leg Size (X, Y, Z):", 0.08, 2.5, 0.02, Vector3(0.17, 0.72, 0.17), func(v: Vector3):
		if _updating_ui: return
		_ensure_npc_humanoid()["leg_size"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)

	# Multi-Part Creature Builder Controls
	npc_custom_parts_box = VBoxContainer.new()
	npc_custom_parts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	npc_custom_parts_box.add_theme_constant_override("separation", 5)
	left_npc_panel.add_child(npc_custom_parts_box)

	_add_header(npc_custom_parts_box, "CREATURE MESH PARTS")
	npc_parts_list = ItemList.new()
	npc_parts_list.custom_minimum_size = Vector2(0, 85)
	npc_parts_list.item_selected.connect(func(idx: int):
		selected_npc_part_idx = idx
		_populate_npc_ui()
	)
	npc_custom_parts_box.add_child(npc_parts_list)

	var cp_btns := HBoxContainer.new()
	npc_custom_parts_box.add_child(cp_btns)
	var add_cp_btn := Button.new()
	add_cp_btn.text = "+ Add Part"
	add_cp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_cp_btn.pressed.connect(_on_add_npc_part)
	cp_btns.add_child(add_cp_btn)

	var del_cp_btn := Button.new()
	del_cp_btn.text = "Remove Part"
	del_cp_btn.pressed.connect(_on_remove_npc_part)
	cp_btns.add_child(del_cp_btn)

	npc_part_name_edit = _add_labeled_line_edit(npc_custom_parts_box, "Part Name:", "CreatureCore", func(v: String):
		if _updating_ui: return
		_current_npc_part()["name"] = v
		_refresh_npc_parts_list()
		_rebuild_preview()
	)
	npc_part_shape_option = _add_labeled_option(npc_custom_parts_box, "Shape:", SHAPE_MODES, func(idx: int):
		if _updating_ui: return
		_current_npc_part()["shape"] = SHAPE_MODES[idx]
		_rebuild_preview()
	)
	npc_part_sz_spins = _add_vec3_spins(npc_custom_parts_box, "Part Size (X, Y, Z):", 0.05, 8.0, 0.05, Vector3.ONE, func(v: Vector3):
		if _updating_ui: return
		_current_npc_part()["size"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	npc_part_pos_spins = _add_vec3_spins(npc_custom_parts_box, "Part Offset (X, Y, Z):", -6.0, 6.0, 0.05, Vector3.ZERO, func(v: Vector3):
		if _updating_ui: return
		_current_npc_part()["position"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)
	npc_part_rot_spins = _add_vec3_spins(npc_custom_parts_box, "Part Rot (Deg):", -360.0, 360.0, 5.0, Vector3.ZERO, func(v: Vector3):
		if _updating_ui: return
		_current_npc_part()["rotation"] = [v.x, v.y, v.z]
		_rebuild_preview()
	)

	# NPC Surface Material & PS1 Effects
	_add_header(left_npc_panel, "NPC TEXTURE & PS1 SHADER")
	npc_mat_slot_option = _add_labeled_option(left_npc_panel, "Body Region:", NPC_MAT_SLOT_LABELS, func(idx: int):
		selected_npc_mat_slot = NPC_MAT_SLOTS[idx]
		_populate_npc_material_ui()
	)

	npc_mat_shader_option = _add_labeled_option(left_npc_panel, "Shader File:", ["ps1_surface"], func(idx: int):
		if _updating_ui or npc_mat_shader_option.selected < 0: return
		var s_name := npc_mat_shader_option.get_item_text(idx)
		_active_npc_material_dict()["shader_path"] = "res://shaders/%s.gdshader" % s_name
		_rebuild_preview()
	)

	npc_mat_color = _add_labeled_color(left_npc_panel, "Albedo Tint:", Color.WHITE, func(c: Color):
		if _updating_ui: return
		_active_npc_material_dict()["albedo_color"] = [c.r, c.g, c.b, 1.0]
		_rebuild_preview()
	)
	npc_mat_tex_option = _add_labeled_option(left_npc_panel, "Texture:", TEXTURE_MODES, func(idx: int):
		if _updating_ui: return
		_active_npc_material_dict()["texture_mode"] = TEXTURE_MODES[idx]
		_rebuild_preview()
	)
	npc_mat_custom_tex_edit = _add_labeled_line_edit(left_npc_panel, "Image Path:", "", func(v: String):
		if _updating_ui: return
		_active_npc_material_dict()["custom_texture_path"] = v
		_rebuild_preview()
	)
	npc_mat_uv_spins = _add_vec2_spins(left_npc_panel, "UV Scale (X, Y):", 0.1, 20.0, 0.25, Vector2(1.5, 1.5), func(v: Vector2):
		if _updating_ui: return
		_active_npc_material_dict()["uv_scale"] = [v.x, v.y]
		_rebuild_preview()
	)
	npc_mat_snap_chk = _add_labeled_checkbox(left_npc_panel, "PS1 Vertex Snapping (Jitter)", true, func(on: bool):
		if _updating_ui: return
		_active_npc_material_dict()["vertex_snap_enabled"] = on
		_rebuild_preview()
	)
	npc_mat_affine_slider = _add_labeled_slider(left_npc_panel, "Affine Warping:", 0.0, 1.0, 0.05, 1.0, func(v: float):
		if _updating_ui: return
		_active_npc_material_dict()["affine_amount"] = v
		_rebuild_preview()
	)


func _build_right_npc_panel() -> void:
	_add_header(right_npc_panel, "AI BEHAVIOR & MOVEMENT")

	npc_behavior_option = _add_labeled_option(right_npc_panel, "Behavior:", NPC_BEHAVIOR_MODES, func(idx: int):
		if _updating_ui: return
		_ensure_npc_subdict("behavior")["mode"] = NPC_BEHAVIOR_MODES[idx]
		_rebuild_preview()
	)

	npc_speed_spin = _add_labeled_spin(right_npc_panel, "Walk Speed:", 0.2, 8.0, 0.1, 1.65, func(v: float):
		if _updating_ui: return
		_ensure_npc_subdict("behavior")["walk_speed"] = v
	)

	npc_detect_spin = _add_labeled_spin(right_npc_panel, "Sight Range:", 1.0, 30.0, 0.5, 8.5, func(v: float):
		if _updating_ui: return
		_ensure_npc_subdict("behavior")["detection_range"] = v
	)

	npc_wander_spin = _add_labeled_spin(right_npc_panel, "Wander Radius:", 0.5, 20.0, 0.5, 4.0, func(v: float):
		if _updating_ui: return
		_ensure_npc_subdict("behavior")["wander_radius"] = v
	)

	_add_header(right_npc_panel, "PROCEDURAL PS1 ANIMATION")
	npc_anim_option = _add_labeled_option(right_npc_panel, "Preview / Idle Anim:", NPC_ANIM_STYLES, func(idx: int):
		if _updating_ui: return
		_ensure_npc_subdict("animation")["style"] = NPC_ANIM_STYLES[idx]
		_rebuild_preview()
	)

	npc_anim_speed_spin = _add_labeled_spin(right_npc_panel, "Anim Speed:", 0.1, 4.0, 0.1, 1.0, func(v: float):
		if _updating_ui: return
		_ensure_npc_subdict("animation")["speed"] = v
		_rebuild_preview()
	)

	npc_twitch_slider = _add_labeled_slider(right_npc_panel, "Eerie Head Twitch:", 0.0, 1.5, 0.05, 0.30, func(v: float):
		if _updating_ui: return
		_ensure_npc_subdict("animation")["head_twitch"] = v
		_rebuild_preview()
	)

	_add_header(right_npc_panel, "INTERACTION & DIALOGUE")
	npc_interact_chk = _add_labeled_checkbox(right_npc_panel, "Player Can Interact (Press E)", true, func(on: bool):
		if _updating_ui: return
		_ensure_npc_subdict("interaction")["enabled"] = on
	)

	npc_prompt_edit = _add_labeled_line_edit(right_npc_panel, "HUD Prompt:", "[E] Talk", func(v: String):
		if _updating_ui: return
		_ensure_npc_subdict("interaction")["prompt"] = v
	)

	var dlg_lbl := Label.new()
	dlg_lbl.text = "Dialogue Lines (one line per press):"
	right_npc_panel.add_child(dlg_lbl)

	npc_dialogue_edit = TextEdit.new()
	npc_dialogue_edit.custom_minimum_size = Vector2(0, 150)
	npc_dialogue_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	npc_dialogue_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	npc_dialogue_edit.text_changed.connect(func():
		if _updating_ui: return
		var lines := npc_dialogue_edit.text.split("\n", false)
		var arr: Array = []
		for ln in lines:
			if not ln.strip_edges().is_empty():
				arr.append(ln.strip_edges())
		_ensure_npc_subdict("interaction")["dialogue"] = arr
	)
	right_npc_panel.add_child(npc_dialogue_edit)


func _build_left_shader_panel() -> void:
	_add_header(left_shader_panel, "SHADER LIBRARY")

	var load_row := HBoxContainer.new()
	left_shader_panel.add_child(load_row)
	shader_saved_dropdown = OptionButton.new()
	shader_saved_dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shader_saved_dropdown.clip_text = true
	load_row.add_child(shader_saved_dropdown)

	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_selected_shader)
	load_row.add_child(load_btn)

	shader_name_edit = _add_labeled_line_edit(left_shader_panel, "Shader Name:", "ps1_surface", func(v: String):
		current_shader_name = v
	)

	var new_btns := HBoxContainer.new()
	left_shader_panel.add_child(new_btns)
	var new_spatial_btn := Button.new()
	new_spatial_btn.text = "+ New 3D Spatial"
	new_spatial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_spatial_btn.pressed.connect(_on_new_spatial_shader)
	new_btns.add_child(new_spatial_btn)

	var new_post_btn := Button.new()
	new_post_btn.text = "+ New Post-FX"
	new_post_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_post_btn.pressed.connect(_on_new_post_shader)
	new_btns.add_child(new_post_btn)

	var save_btn := Button.new()
	save_btn.text = "Save Shader (res://shaders/*.gdshader)"
	save_btn.pressed.connect(_on_save_shader)
	left_shader_panel.add_child(save_btn)

	var compile_btn := Button.new()
	compile_btn.text = "Apply / Compile Preview Now"
	compile_btn.pressed.connect(_apply_shader_code_to_preview)
	left_shader_panel.add_child(compile_btn)

	shader_live_chk = _add_labeled_checkbox(left_shader_panel, "Live Compile While Typing", true, func(on: bool):
		shader_live_compile = on
	)

	_add_header(left_shader_panel, "3D ENVIRONMENT PREVIEW")
	shader_env_option = _add_labeled_option(left_shader_panel, "3D Scene:", SHADER_PREVIEW_ENVS, func(idx: int):
		shader_preview_env_idx = idx
		_reset_camera_for_mode()
		_rebuild_preview()
	)

	shader_tex_option = _add_labeled_option(left_shader_panel, "Test Texture:", TEXTURE_MODES, func(idx: int):
		shader_preview_tex_mode = TEXTURE_MODES[idx]
		_update_live_shader_uniforms()
	)
	shader_tex_option.selected = maxi(0, TEXTURE_MODES.find(shader_preview_tex_mode))

	shader_tint_picker = _add_labeled_color(left_shader_panel, "Test Tint:", shader_preview_tint, func(c: Color):
		shader_preview_tint = c
		_update_live_shader_uniforms()
	)

	shader_type_label = Label.new()
	shader_type_label.text = "Detected Type: spatial (3D Surface)"
	shader_type_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shader_type_label.add_theme_color_override("font_color", Color(0.68, 0.85, 0.95))
	left_shader_panel.add_child(shader_type_label)


func _build_shader_code_panel() -> void:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	shader_code_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var header_hbox := HBoxContainer.new()
	vbox.add_child(header_hbox)

	var lbl := Label.new()
	lbl.text = "GODOT SHADER CODE EDITOR (.gdshader)"
	lbl.add_theme_color_override("font_color", Color(0.90, 0.75, 0.48))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(lbl)

	var quick_save_btn := Button.new()
	quick_save_btn.text = "Save .gdshader"
	quick_save_btn.pressed.connect(_on_save_shader)
	header_hbox.add_child(quick_save_btn)

	shader_code_edit = CodeEdit.new()
	shader_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shader_code_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shader_code_edit.gutters_draw_line_numbers = true
	shader_code_edit.indent_automatic = true
	shader_code_edit.auto_brace_completion_enabled = true
	shader_code_edit.auto_brace_completion_highlight_matching = true
	shader_code_edit.syntax_highlighter = _create_gdshader_highlighter()
	shader_code_edit.text_changed.connect(func():
		if _updating_ui:
			return
		if shader_live_compile:
			_apply_shader_code_to_preview()
	)
	vbox.add_child(shader_code_edit)


func _create_gdshader_highlighter() -> CodeHighlighter:
	var hl := CodeHighlighter.new()
	hl.number_color = Color(0.68, 0.88, 0.65)
	hl.symbol_color = Color(0.85, 0.85, 0.90)
	hl.function_color = Color(0.55, 0.80, 0.98)
	hl.member_variable_color = Color(0.88, 0.78, 0.62)

	var keywords: Array[String] = [
		"shader_type", "render_mode", "uniform", "varying", "const",
		"if", "else", "for", "while", "return", "discard", "in", "out", "inout",
		"spatial", "canvas_item", "sky", "fog", "particles",
		"true", "false"
	]
	for kw in keywords:
		hl.add_keyword_color(kw, Color(0.96, 0.56, 0.48))

	var types: Array[String] = [
		"void", "bool", "int", "uint", "float",
		"vec2", "vec3", "vec4", "ivec2", "ivec3", "ivec4",
		"mat2", "mat3", "mat4", "sampler2D", "samplerCube"
	]
	for tp in types:
		hl.add_keyword_color(tp, Color(0.48, 0.86, 0.78))

	var builtins: Array[String] = [
		"VERTEX", "NORMAL", "UV", "UV2", "COLOR", "POSITION",
		"MODELVIEW_MATRIX", "PROJECTION_MATRIX", "VIEW_MATRIX", "WORLD_MATRIX", "MODEL_MATRIX",
		"ALBEDO", "ALPHA", "ROUGHNESS", "METALLIC", "EMISSION", "SPECULAR",
		"SCREEN_UV", "FRAGCOORD", "TIME", "PI", "TAU"
	]
	for bi in builtins:
		hl.add_keyword_color(bi, Color(0.95, 0.82, 0.42))

	hl.add_color_region("//", "", Color(0.50, 0.56, 0.60), true)
	hl.add_color_region("/*", "*/", Color(0.50, 0.56, 0.60), false)
	return hl


func _switch_mode(new_mode: Mode) -> void:
	# Restore saved post-process shader when leaving Shader Editor
	if current_mode == Mode.SHADER_EDITOR and new_mode != Mode.SHADER_EDITOR and preview_post_rect != null:
		var post_mat := preview_post_rect.material as ShaderMaterial
		if post_mat != null and _saved_post_shader != null:
			post_mat.shader = _saved_post_shader

	current_mode = new_mode
	mode_btn_object.button_pressed = (new_mode == Mode.OBJECT_EDITOR)
	mode_btn_room.button_pressed = (new_mode == Mode.ROOM_EDITOR)
	mode_btn_shader.button_pressed = (new_mode == Mode.SHADER_EDITOR)
	mode_btn_npc.button_pressed = (new_mode == Mode.NPC_EDITOR)

	left_object_panel.visible = (new_mode == Mode.OBJECT_EDITOR)
	right_object_panel.visible = (new_mode == Mode.OBJECT_EDITOR)
	left_room_panel.visible = (new_mode == Mode.ROOM_EDITOR)
	right_room_panel.visible = (new_mode == Mode.ROOM_EDITOR)
	left_shader_panel.visible = (new_mode == Mode.SHADER_EDITOR)
	left_npc_panel.visible = (new_mode == Mode.NPC_EDITOR)
	right_npc_panel.visible = (new_mode == Mode.NPC_EDITOR)

	right_panel_bg.visible = (new_mode != Mode.SHADER_EDITOR)
	shader_code_panel.visible = (new_mode == Mode.SHADER_EDITOR)

	var grid := preview_root_3d.get_node_or_null("ObjectFloorGrid")
	if grid != null:
		grid.visible = (new_mode == Mode.OBJECT_EDITOR or new_mode == Mode.NPC_EDITOR)
	preview_key_light.visible = (new_mode == Mode.OBJECT_EDITOR or new_mode == Mode.NPC_EDITOR or (new_mode == Mode.SHADER_EDITOR and shader_preview_env_idx != 2))

	if hint_lbl != null:
		if new_mode == Mode.SHADER_EDITOR:
			hint_lbl.text = "Shader Editor: Edit .gdshader code on the right to preview live on the 3D scene | Left-Drag = Orbit | Right-Drag = Pan | Scroll = Zoom"
		elif new_mode == Mode.ROOM_EDITOR:
			hint_lbl.text = "Room Editor: Drag Red(X) / Green(Y) / Blue(Z) Vector Arrows to move Object or NPC | Left-Click entity to select | Left-Drag = Orbit | Right-Drag = Pan"
		elif new_mode == Mode.NPC_EDITOR:
			hint_lbl.text = "NPC Creator: Customize PS1 body rig, animations, AI behavior & dialogue | Exports to content/npcs/*.json & scenes/npcs/*.tscn"
		else:
			hint_lbl.text = "Object Editor: Left-Drag = Orbit | Right-Drag = Pan | Scroll = Zoom | Toggle Turntable in top bar"

	_refresh_saved_lists()
	if new_mode == Mode.OBJECT_EDITOR:
		_populate_object_ui()
	elif new_mode == Mode.ROOM_EDITOR:
		if selected_item_idx < 0 and not room_cfg.get("items", []).is_empty():
			selected_item_idx = 0
		_populate_room_ui()
	elif new_mode == Mode.NPC_EDITOR:
		_populate_npc_ui()
	else:
		_populate_shader_ui()

	_reset_camera_for_mode()
	_rebuild_preview()


func _reset_camera_for_mode() -> void:
	if current_mode == Mode.OBJECT_EDITOR:
		_cam_target = Vector3(0.0, 0.75, 0.0)
		_cam_yaw = -0.55
		_cam_pitch = -0.32
		_cam_distance = 3.4
	elif current_mode == Mode.NPC_EDITOR:
		_cam_target = Vector3(0.0, 0.95, 0.0)
		_cam_yaw = -0.45
		_cam_pitch = -0.20
		_cam_distance = 2.9
	elif current_mode == Mode.SHADER_EDITOR:
		if shader_preview_env_idx == 2:
			_cam_target = Vector3(0.0, 1.5, 0.0)
			_cam_yaw = -0.35
			_cam_pitch = -0.25
			_cam_distance = 8.5
		else:
			_cam_target = Vector3(0.0, 0.85, 0.0)
			_cam_yaw = -0.55
			_cam_pitch = -0.30
			_cam_distance = 3.8
	else:
		_cam_target = Vector3(0.0, 1.5, 0.0)
		_cam_yaw = -0.45
		_cam_pitch = -0.45
		_cam_distance = 12.0
	_update_camera_transform()


func _update_camera_transform() -> void:
	if preview_camera == null:
		return
	var dir := Vector3(
		cos(_cam_pitch) * sin(_cam_yaw),
		-sin(_cam_pitch),
		cos(_cam_pitch) * cos(_cam_yaw)
	)
	preview_camera.position = _cam_target + dir * _cam_distance
	preview_camera.look_at(_cam_target, Vector3.UP)
	_update_gizmo_scale()


func _update_gizmo_scale() -> void:
	if gizmo_root != null and gizmo_root.visible and preview_camera != null:
		var dist := preview_camera.global_position.distance_to(gizmo_root.global_position)
		var s := clampf(dist * 0.14, 0.55, 3.2)
		gizmo_root.scale = Vector3(s, s, s)


func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if current_mode == Mode.ROOM_EDITOR:
					var hit_axis := _pick_gizmo_axis_at_screen_pos(event.position)
					var sel_ent := _get_selected_room_entity_dict()
					if hit_axis >= 0 and not sel_ent.is_empty():
						_dragging_gizmo_axis = hit_axis
						_set_gizmo_highlight(hit_axis)
						var pos_arr: Array = sel_ent.get("position", [0.0, 0.0, 0.0])
						_gizmo_drag_start_pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
						_gizmo_drag_start_param = _get_axis_param_at_screen_pos(event.position, gizmo_root.global_position, hit_axis)
						var axis_names: Array[String] = ["X", "Y", "Z"]
						_set_status("Dragging %s-Axis Vector Arrow..." % axis_names[hit_axis])
						return
					# Click to select an object or NPC in the 3D room if not clicking gizmo
					if _try_select_room_item_at_screen_pos(event.position):
						var picked := _get_selected_room_entity_dict()
						_set_status("Selected '%s'" % str(picked.get("instance_name", "Entity")))
				_orbit_dragging = true
			else:
				if _dragging_gizmo_axis >= 0:
					_dragging_gizmo_axis = -1
					_set_gizmo_highlight(_hovered_gizmo_axis)
					_set_status("Moved item position.")
				_orbit_dragging = false
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			_pan_dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_cam_distance = maxf(0.6, _cam_distance * 0.88)
			_update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_cam_distance = minf(50.0, _cam_distance * 1.12)
			_update_camera_transform()

	elif event is InputEventMouseMotion:
		if _dragging_gizmo_axis >= 0 and current_mode == Mode.ROOM_EDITOR:
			var sel_ent := _get_selected_room_entity_dict()
			if not sel_ent.is_empty():
				var y_off := 0.85 if room_selection_kind == "npc" else 0.6
				var drag_origin := _gizmo_drag_start_pos + Vector3(0.0, y_off, 0.0)
				var cur_param := _get_axis_param_at_screen_pos(event.position, drag_origin, _dragging_gizmo_axis)
				var delta_param := cur_param - _gizmo_drag_start_param
				var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
				var new_pos := _gizmo_drag_start_pos + axes[_dragging_gizmo_axis] * delta_param
				# Snap to 0.05m increments for clean PS1 placement
				new_pos = Vector3(
					snappedf(new_pos.x, 0.05),
					snappedf(new_pos.y, 0.05),
					snappedf(new_pos.z, 0.05)
				)
				sel_ent["position"] = [new_pos.x, new_pos.y, new_pos.z]
				_update_selected_item_node_fast(new_pos)
				_populate_room_item_inspector()
			return

		if current_mode == Mode.ROOM_EDITOR and not _orbit_dragging and not _pan_dragging:
			var hover_axis := _pick_gizmo_axis_at_screen_pos(event.position)
			if hover_axis != _hovered_gizmo_axis:
				_hovered_gizmo_axis = hover_axis
				_set_gizmo_highlight(_hovered_gizmo_axis)

		if _orbit_dragging:
			_cam_yaw -= event.relative.x * 0.008
			_cam_pitch = clampf(_cam_pitch - event.relative.y * 0.008, -1.45, 1.45)
			_update_camera_transform()
		elif _pan_dragging:
			var right := preview_camera.global_transform.basis.x
			var up := preview_camera.global_transform.basis.y
			var pan_speed := _cam_distance * 0.0025
			_cam_target -= right * event.relative.x * pan_speed
			_cam_target += up * event.relative.y * pan_speed
			_update_camera_transform()


func _update_selected_item_node_fast(new_pos: Vector3) -> void:
	# Directly move the live 3D node and gizmo during arrow drag without full scene rebuild
	if preview_content_holder.get_child_count() > 0:
		var room_node := preview_content_holder.get_child(0)
		if room_selection_kind == "npc":
			var npcs_holder := room_node.get_node_or_null("NPCs")
			if npcs_holder != null and selected_room_npc_idx >= 0 and selected_room_npc_idx < npcs_holder.get_child_count():
				var npc_node := npcs_holder.get_child(selected_room_npc_idx)
				if npc_node is Node3D:
					npc_node.position = new_pos
		else:
			var items_holder := room_node.get_node_or_null("Items")
			if items_holder != null and selected_item_idx >= 0 and selected_item_idx < items_holder.get_child_count():
				var item_node := items_holder.get_child(selected_item_idx)
				if item_node is Node3D:
					item_node.position = new_pos
	_update_room_selection_highlight()


func _rebuild_preview() -> void:
	for child in preview_content_holder.get_children():
		child.queue_free()

	if current_mode == Mode.OBJECT_EDITOR:
		preview_selection_box.visible = false
		if gizmo_root != null:
			gizmo_root.visible = false
		var obj_node := SimulacrumBuilder.build_object_node(object_cfg)
		preview_content_holder.add_child(obj_node)
	elif current_mode == Mode.NPC_EDITOR:
		preview_selection_box.visible = false
		if gizmo_root != null:
			gizmo_root.visible = false
		var npc_node := SimulacrumBuilder.build_npc_node(npc_cfg, true)
		preview_content_holder.add_child(npc_node)
	elif current_mode == Mode.SHADER_EDITOR:
		preview_selection_box.visible = false
		if gizmo_root != null:
			gizmo_root.visible = false
		var grid := preview_root_3d.get_node_or_null("ObjectFloorGrid")
		if grid != null:
			grid.visible = (shader_preview_env_idx == 1 or shader_preview_env_idx == 3)
		preview_key_light.visible = (shader_preview_env_idx != 2)
		var showcase := _build_shader_preview_environment()
		preview_content_holder.add_child(showcase)
		_apply_shader_code_to_preview()
	else:
		var room_node := SimulacrumBuilder.build_room_node(room_cfg, false)
		preview_content_holder.add_child(room_node)
		_update_room_selection_highlight()


func _build_shader_preview_environment() -> Node3D:
	if shader_preview_env_idx == 1:
		return SimulacrumBuilder.build_object_node(object_cfg)
	elif shader_preview_env_idx == 2:
		return SimulacrumBuilder.build_room_node(room_cfg, false)
	elif shader_preview_env_idx == 3:
		return SimulacrumBuilder.build_npc_node(npc_cfg, true)

	# Default 3D Showcase Environment: PS1 floor + subdivided sphere + beveled box + warm point light + fog
	var env_root := Node3D.new()
	env_root.name = "ShaderShowcase3D"

	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var proc_sky := ProceduralSkyMaterial.new()
	proc_sky.sky_top_color = Color(0.06, 0.08, 0.12)
	proc_sky.sky_horizon_color = Color(0.20, 0.22, 0.26)
	proc_sky.ground_horizon_color = Color(0.14, 0.15, 0.17)
	proc_sky.ground_bottom_color = Color(0.05, 0.05, 0.06)
	sky.sky_material = proc_sky
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.23, 0.26)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.14, 0.15, 0.17)
	env.fog_density = 0.06
	world_env.environment = env
	env_root.add_child(world_env)

	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "ShowcaseFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(10.0, 10.0)
	plane.subdivide_width = 8
	plane.subdivide_depth = 8
	floor_mesh.mesh = plane
	env_root.add_child(floor_mesh)

	var sphere_inst := MeshInstance3D.new()
	sphere_inst.name = "ShowcaseSphere"
	var sphere := SphereMesh.new()
	sphere.radius = 0.65
	sphere.height = 1.3
	sphere.radial_segments = 16
	sphere.rings = 10
	sphere_inst.mesh = sphere
	sphere_inst.position = Vector3(-0.85, 0.75, 0.0)
	env_root.add_child(sphere_inst)

	var box_inst := MeshInstance3D.new()
	box_inst.name = "ShowcaseBox"
	var box := BoxMesh.new()
	box.size = Vector3(1.05, 1.05, 1.05)
	box.subdivide_width = 4
	box.subdivide_height = 4
	box.subdivide_depth = 4
	box_inst.mesh = box
	box_inst.position = Vector3(0.85, 0.6, 0.0)
	box_inst.rotation_degrees = Vector3(0.0, 28.0, 0.0)
	env_root.add_child(box_inst)

	var warm_light := OmniLight3D.new()
	warm_light.position = Vector3(0.0, 2.4, 1.6)
	warm_light.light_color = Color(0.95, 0.82, 0.60)
	warm_light.light_energy = 1.35
	warm_light.omni_range = 9.0
	env_root.add_child(warm_light)

	return env_root


func _update_room_selection_highlight() -> void:
	if current_mode != Mode.ROOM_EDITOR:
		preview_selection_box.visible = false
		if gizmo_root != null:
			gizmo_root.visible = false
		return
	var sel_ent := _get_selected_room_entity_dict()
	if not sel_ent.is_empty():
		var pos_arr: Array = sel_ent.get("position", [0.0, 0.0, 0.0])
		var y_off := 0.85 if room_selection_kind == "npc" else 0.6
		var center_pos := Vector3(float(pos_arr[0]), float(pos_arr[1]) + y_off, float(pos_arr[2]))
		preview_selection_box.position = center_pos
		preview_selection_box.visible = true
		if gizmo_root != null:
			gizmo_root.position = center_pos
			gizmo_root.visible = true
			_update_gizmo_scale()
	else:
		preview_selection_box.visible = false
		if gizmo_root != null:
			gizmo_root.visible = false


func _current_part() -> Dictionary:
	var parts: Array = object_cfg.get("parts", [])
	if parts.is_empty():
		parts.append(SimulacrumBuilder.default_part_config("BaseMesh"))
	selected_part_idx = clampi(selected_part_idx, 0, parts.size() - 1)
	return parts[selected_part_idx]


func _current_part_mat() -> Dictionary:
	var part := _current_part()
	if not part.has("material"):
		part["material"] = SimulacrumBuilder.default_material_config()
	return part["material"]


func _refresh_saved_lists() -> void:
	var objs := SimulacrumBuilder.list_saved_objects()
	obj_saved_dropdown.clear()
	room_catalog_option.clear()
	for o in objs:
		obj_saved_dropdown.add_item(o)
		room_catalog_option.add_item(o)

	var rooms := SimulacrumBuilder.list_saved_rooms()
	room_saved_dropdown.clear()
	for r in rooms:
		room_saved_dropdown.add_item(r)

	var npcs := SimulacrumBuilder.list_saved_npcs()
	npc_saved_dropdown.clear()
	room_npc_catalog_option.clear()
	for n in npcs:
		npc_saved_dropdown.add_item(n)
		room_npc_catalog_option.add_item(n)

	var shaders := SimulacrumBuilder.list_saved_shaders()
	shader_saved_dropdown.clear()
	obj_mat_shader_option.clear()
	room_surf_shader_option.clear()
	npc_mat_shader_option.clear()
	for s in shaders:
		shader_saved_dropdown.add_item(s)
		# Only list spatial shaders (or non-post-process shaders) in surface shader dropdowns
		var code := SimulacrumBuilder.load_shader_code(s)
		if not code.contains("shader_type canvas_item"):
			obj_mat_shader_option.add_item(s)
			room_surf_shader_option.add_item(s)
			npc_mat_shader_option.add_item(s)
	if obj_mat_shader_option.item_count == 0:
		obj_mat_shader_option.add_item("ps1_surface")
	if room_surf_shader_option.item_count == 0:
		room_surf_shader_option.add_item("ps1_surface")
	if npc_mat_shader_option.item_count == 0:
		npc_mat_shader_option.add_item("ps1_surface")


func _refresh_parts_list_labels() -> void:
	obj_parts_list.clear()
	var parts: Array = object_cfg.get("parts", [])
	for idx in parts.size():
		var p: Dictionary = parts[idx]
		obj_parts_list.add_item("%d: %s (%s)" % [idx + 1, str(p.get("name", "Part")), str(p.get("shape", "box"))])
	if selected_part_idx >= 0 and selected_part_idx < parts.size():
		obj_parts_list.select(selected_part_idx)


func _populate_object_ui() -> void:
	_updating_ui = true
	obj_name_edit.text = str(object_cfg.get("name", "custom_object"))
	_refresh_parts_list_labels()

	var part := _current_part()
	part_name_edit.text = str(part.get("name", "BaseMesh"))

	var shape_idx := SHAPE_MODES.find(str(part.get("shape", "box")))
	part_shape_option.selected = maxi(0, shape_idx)
	part_model_path_edit.text = str(part.get("model_path", ""))

	var sz: Array = part.get("size", [1.0, 1.0, 1.0])
	part_size_x.value = float(sz[0])
	part_size_y.value = float(sz[1])
	part_size_z.value = float(sz[2])

	part_subdiv_spin.value = int(part.get("subdivide", 2))

	var pos: Array = part.get("position", [0.0, 0.5, 0.0])
	part_pos_x.value = float(pos[0])
	part_pos_y.value = float(pos[1])
	part_pos_z.value = float(pos[2])

	var rot: Array = part.get("rotation", [0.0, 0.0, 0.0])
	part_rot_x.value = float(rot[0])
	part_rot_y.value = float(rot[1])
	part_rot_z.value = float(rot[2])

	part_collision_chk.button_pressed = bool(part.get("collision", true))

	var mat := _current_part_mat()
	var s_path := str(mat.get("shader_path", SimulacrumBuilder.PS1_SURFACE_SHADER_PATH))
	var s_base := s_path.get_file().trim_suffix(".gdshader")
	_select_option_by_text(obj_mat_shader_option, s_base)

	var col: Array = mat.get("albedo_color", [0.75, 0.75, 0.75, 1.0])
	obj_mat_color.color = Color(float(col[0]), float(col[1]), float(col[2]), 1.0)

	var tex_idx := TEXTURE_MODES.find(str(mat.get("texture_mode", "procedural_concrete")))
	obj_mat_tex_option.selected = maxi(0, tex_idx)
	obj_mat_custom_tex_edit.text = str(mat.get("custom_texture_path", ""))

	var uvs: Array = mat.get("uv_scale", [2.0, 2.0])
	obj_mat_uv_x.value = float(uvs[0])
	obj_mat_uv_y.value = float(uvs[1])

	obj_mat_snap_chk.button_pressed = bool(mat.get("vertex_snap_enabled", true))
	var sres: Array = mat.get("snap_resolution", [213.0, 120.0])
	obj_mat_snap_x.value = float(sres[0])
	obj_mat_snap_y.value = float(sres[1])

	obj_mat_affine_slider.value = float(mat.get("affine_amount", 1.0))
	obj_mat_dark_start.value = float(mat.get("vertex_darkening_start", 4.0))
	obj_mat_dark_end.value = float(mat.get("vertex_darkening_end", 18.0))

	var l_cfg: Dictionary = object_cfg.get("light", {})
	obj_light_chk.button_pressed = bool(l_cfg.get("enabled", false))
	var lcol: Array = l_cfg.get("color", [0.95, 0.80, 0.55])
	obj_light_color.color = Color(float(lcol[0]), float(lcol[1]), float(lcol[2]))
	obj_light_energy.value = float(l_cfg.get("energy", 1.2))
	obj_light_range.value = float(l_cfg.get("range", 6.0))

	_updating_ui = false


func _ensure_room_skybox_dict() -> Dictionary:
	if not room_cfg.has("skybox") or not (room_cfg["skybox"] is Dictionary):
		room_cfg["skybox"] = {
			"mode": "procedural_sky",
			"background_color": [0.10, 0.11, 0.13],
			"sky_top_color": [0.06, 0.07, 0.10],
			"sky_horizon_color": [0.22, 0.24, 0.27],
			"ground_horizon_color": [0.16, 0.17, 0.19],
			"ground_bottom_color": [0.05, 0.05, 0.06],
			"sky_energy": 0.85,
			"panorama_path": ""
		}
	return room_cfg["skybox"]


func _populate_room_ui() -> void:
	_updating_ui = true
	room_name_edit.text = str(room_cfg.get("name", "silent_corridor"))
	var dims: Array = room_cfg.get("dimensions", [12.0, 4.0, 24.0])
	room_dim_w.value = float(dims[0])
	room_dim_h.value = float(dims[1])
	room_dim_d.value = float(dims[2])

	room_floor_chk.button_pressed = bool(room_cfg.get("has_floor", true))
	room_ceil_chk.button_pressed = bool(room_cfg.get("has_ceiling", true))
	room_wall_n_chk.button_pressed = bool(room_cfg.get("wall_north", true))
	room_wall_s_chk.button_pressed = bool(room_cfg.get("wall_south", true))
	room_wall_e_chk.button_pressed = bool(room_cfg.get("wall_east", true))
	room_wall_w_chk.button_pressed = bool(room_cfg.get("wall_west", true))

	room_floor_thick_spin.value = float(room_cfg.get("floor_thickness", 0.4))
	room_floor_y_spin.value = float(room_cfg.get("floor_y_offset", 0.0))
	room_floor_subdiv_spin.value = int(room_cfg.get("floor_subdivide", 6))

	room_ceil_thick_spin.value = float(room_cfg.get("ceiling_thickness", 0.4))
	room_ceil_y_spin.value = float(room_cfg.get("ceiling_y_offset", 0.0))
	room_ceil_subdiv_spin.value = int(room_cfg.get("ceiling_subdivide", 6))

	var sky := _ensure_room_skybox_dict()
	var sky_idx := SKYBOX_MODES.find(str(sky.get("mode", "procedural_sky")))
	room_sky_mode_option.selected = maxi(0, sky_idx)
	var top_col: Array = sky.get("sky_top_color", [0.06, 0.07, 0.10])
	room_sky_top_color.color = Color(float(top_col[0]), float(top_col[1]), float(top_col[2]))
	var hor_col: Array = sky.get("sky_horizon_color", [0.22, 0.24, 0.27])
	room_sky_horizon_color.color = Color(float(hor_col[0]), float(hor_col[1]), float(hor_col[2]))
	var gnd_col: Array = sky.get("ground_bottom_color", [0.05, 0.05, 0.06])
	room_sky_ground_color.color = Color(float(gnd_col[0]), float(gnd_col[1]), float(gnd_col[2]))
	room_sky_energy_spin.value = float(sky.get("sky_energy", 0.85))
	room_sky_pano_edit.text = str(sky.get("panorama_path", ""))

	room_fog_chk.button_pressed = bool(room_cfg.get("fog_enabled", true))
	var fcol: Array = room_cfg.get("fog_color", [0.14, 0.15, 0.16])
	room_fog_color.color = Color(float(fcol[0]), float(fcol[1]), float(fcol[2]))
	room_fog_density.value = float(room_cfg.get("fog_density", 0.14))

	_updating_ui = false
	_populate_room_surface_ui()
	_refresh_room_items_list()
	_refresh_room_npcs_list()
	_populate_room_item_inspector()
	_refresh_room_lights_list()
	_populate_room_light_inspector()


func _populate_room_surface_ui() -> void:
	_updating_ui = true
	if not room_cfg.has(room_surface_target) or not (room_cfg[room_surface_target] is Dictionary):
		room_cfg[room_surface_target] = SimulacrumBuilder.default_material_config()
	var mat: Dictionary = room_cfg[room_surface_target]
	var s_idx := ROOM_SURFACE_TARGETS.find(room_surface_target)
	room_surface_selector.selected = maxi(0, s_idx)

	var s_path := str(mat.get("shader_path", SimulacrumBuilder.PS1_SURFACE_SHADER_PATH))
	var s_base := s_path.get_file().trim_suffix(".gdshader")
	_select_option_by_text(room_surf_shader_option, s_base)

	var col: Array = mat.get("albedo_color", [0.4, 0.4, 0.4, 1.0])
	room_surf_color.color = Color(float(col[0]), float(col[1]), float(col[2]))
	var tidx := TEXTURE_MODES.find(str(mat.get("texture_mode", "procedural_concrete")))
	room_surf_tex_option.selected = maxi(0, tidx)
	room_surf_custom_tex_edit.text = str(mat.get("custom_texture_path", ""))
	var uvs: Array = mat.get("uv_scale", [8.0, 8.0])
	room_surf_uv_x.value = float(uvs[0])
	room_surf_uv_y.value = float(uvs[1])
	room_surf_snap_chk.button_pressed = bool(mat.get("vertex_snap_enabled", true))
	room_surf_affine.value = float(mat.get("affine_amount", 1.0))
	room_surf_dark_start.value = float(mat.get("vertex_darkening_start", 4.0))
	room_surf_dark_end.value = float(mat.get("vertex_darkening_end", 18.0))
	_updating_ui = false


func _refresh_room_items_list() -> void:
	room_items_list.clear()
	var items: Array = room_cfg.get("items", [])
	for idx in items.size():
		var it: Dictionary = items[idx]
		room_items_list.add_item("%d: %s [%s]" % [idx + 1, str(it.get("instance_name", "Item")), str(it.get("object_name", ""))])
	if room_selection_kind == "item" and selected_item_idx >= 0 and selected_item_idx < items.size():
		room_items_list.select(selected_item_idx)


func _refresh_room_npcs_list() -> void:
	if room_npcs_list == null:
		return
	room_npcs_list.clear()
	var npcs: Array = room_cfg.get("npcs", [])
	for idx in npcs.size():
		var n_it: Dictionary = npcs[idx]
		room_npcs_list.add_item("%d: %s [%s]" % [idx + 1, str(n_it.get("instance_name", "NPC")), str(n_it.get("npc_name", ""))])
	if room_selection_kind == "npc" and selected_room_npc_idx >= 0 and selected_room_npc_idx < npcs.size():
		room_npcs_list.select(selected_room_npc_idx)


func _populate_room_item_inspector() -> void:
	_updating_ui = true
	var ent := _get_selected_room_entity_dict()
	if not ent.is_empty():
		item_inst_name_edit.text = str(ent.get("instance_name", "Entity"))
		var pos: Array = ent.get("position", [0.0, 0.0, 0.0])
		item_pos_x.value = float(pos[0])
		item_pos_y.value = float(pos[1])
		item_pos_z.value = float(pos[2])
		var rot: Array = ent.get("rotation", [0.0, 0.0, 0.0])
		item_rot_y.value = float(rot[1])
		var scl: Array = ent.get("scale", [1.0, 1.0, 1.0])
		item_scale_spin.value = float(scl[0])
	else:
		item_inst_name_edit.text = ""
	_updating_ui = false


func _refresh_room_lights_list() -> void:
	room_lights_list.clear()
	var lights: Array = room_cfg.get("lights", [])
	for idx in lights.size():
		var l: Dictionary = lights[idx]
		room_lights_list.add_item("%d: %s" % [idx + 1, str(l.get("name", "Light"))])
	if selected_light_idx >= 0 and selected_light_idx < lights.size():
		room_lights_list.select(selected_light_idx)


func _populate_room_light_inspector() -> void:
	_updating_ui = true
	var lights: Array = room_cfg.get("lights", [])
	if selected_light_idx >= 0 and selected_light_idx < lights.size():
		var l: Dictionary = lights[selected_light_idx]
		var pos: Array = l.get("position", [0.0, 3.4, 0.0])
		rlight_pos_x.value = float(pos[0])
		rlight_pos_y.value = float(pos[1])
		rlight_pos_z.value = float(pos[2])
		var col: Array = l.get("color", [0.85, 0.72, 0.52])
		rlight_color.color = Color(float(col[0]), float(col[1]), float(col[2]))
		rlight_energy.value = float(l.get("energy", 1.0))
		rlight_range.value = float(l.get("range", 9.0))
	_updating_ui = false


# Actions: Object Editor
func _on_load_selected_object() -> void:
	if obj_saved_dropdown.selected < 0:
		return
	var name_to_load := obj_saved_dropdown.get_item_text(obj_saved_dropdown.selected)
	var loaded := SimulacrumBuilder.load_object_json(name_to_load)
	if not loaded.is_empty():
		object_cfg = loaded
		selected_part_idx = 0
		_populate_object_ui()
		_rebuild_preview()
		_set_status("Loaded object '%s'" % name_to_load)


func _on_new_object() -> void:
	object_cfg = SimulacrumBuilder.default_object_config("new_object")
	selected_part_idx = 0
	_populate_object_ui()
	_rebuild_preview()
	_set_status("Created blank object config.")


func _on_save_object() -> void:
	var res := SimulacrumBuilder.save_object(object_cfg)
	_refresh_saved_lists()
	_populate_object_ui()
	_set_status("Saved Object -> %s & %s" % [res["json_path"], res["scene_path"]])


func _on_add_object_part() -> void:
	var parts: Array = object_cfg.get("parts", [])
	var new_part := SimulacrumBuilder.default_part_config("Part_%d" % (parts.size() + 1))
	new_part["position"] = [0.0, 1.0, 0.0]
	parts.append(new_part)
	selected_part_idx = parts.size() - 1
	_populate_object_ui()
	_rebuild_preview()


func _on_duplicate_object_part() -> void:
	var parts: Array = object_cfg.get("parts", [])
	if selected_part_idx >= 0 and selected_part_idx < parts.size():
		var copy: Dictionary = parts[selected_part_idx].duplicate(true)
		copy["name"] = str(copy.get("name", "Part")) + "_Copy"
		parts.append(copy)
		selected_part_idx = parts.size() - 1
		_populate_object_ui()
		_rebuild_preview()


func _on_remove_object_part() -> void:
	var parts: Array = object_cfg.get("parts", [])
	if parts.size() <= 1:
		_set_status("Object must have at least 1 mesh part.")
		return
	parts.remove_at(selected_part_idx)
	selected_part_idx = clampi(selected_part_idx, 0, parts.size() - 1)
	_populate_object_ui()
	_rebuild_preview()


# Actions: Room Editor
func _on_load_selected_room() -> void:
	if room_saved_dropdown.selected < 0:
		return
	var name_to_load := room_saved_dropdown.get_item_text(room_saved_dropdown.selected)
	var loaded := SimulacrumBuilder.load_room_json(name_to_load)
	if not loaded.is_empty():
		room_cfg = loaded
		if not room_cfg.has("npcs"):
			room_cfg["npcs"] = []
		room_selection_kind = "item"
		selected_item_idx = 0 if not room_cfg.get("items", []).is_empty() else -1
		selected_room_npc_idx = -1
		selected_light_idx = 0
		_populate_room_ui()
		_rebuild_preview()
		_set_status("Loaded room '%s'" % name_to_load)


func _on_new_room() -> void:
	room_cfg = SimulacrumBuilder.default_room_config("new_room")
	room_selection_kind = "item"
	selected_item_idx = -1
	selected_room_npc_idx = -1
	selected_light_idx = 0
	_populate_room_ui()
	_rebuild_preview()
	_set_status("Created blank room config.")


func _on_save_room() -> void:
	var res := SimulacrumBuilder.save_room(room_cfg, true)
	_refresh_saved_lists()
	_populate_room_ui()
	_set_status("Saved Room -> %s & %s" % [res["json_path"], res["scene_path"]])


func _on_save_room_as_main() -> void:
	var res := SimulacrumBuilder.save_room(room_cfg, true)
	var node := SimulacrumBuilder.build_room_node(room_cfg, true)
	var packed := PackedScene.new()
	packed.pack(node)
	ResourceSaver.save(packed, "res://scenes/main.tscn")
	node.free()
	_refresh_saved_lists()
	_set_status("Saved Room '%s' AND updated res://scenes/main.tscn!" % res["name"])


func _on_place_item_in_room() -> void:
	if room_catalog_option.selected < 0:
		_set_status("Save an object first to place it in the room.")
		return
	var obj_name := room_catalog_option.get_item_text(room_catalog_option.selected)
	var items: Array = room_cfg.get("items", [])
	var entry := {
		"instance_name": "%s_%d" % [obj_name, items.size() + 1],
		"object_name": obj_name,
		"position": [0.0, 0.0, 0.0],
		"rotation": [0.0, 0.0, 0.0],
		"scale": [1.0, 1.0, 1.0]
	}
	items.append(entry)
	room_selection_kind = "item"
	selected_item_idx = items.size() - 1
	if room_npcs_list != null:
		room_npcs_list.deselect_all()
	_refresh_room_items_list()
	_populate_room_item_inspector()
	_rebuild_preview()
	_set_status("Placed '%s' into room. Drag X/Y/Z arrows to move!" % obj_name)


func _on_place_npc_in_room() -> void:
	if room_npc_catalog_option.selected < 0:
		_set_status("Save an NPC first to place it in the room.")
		return
	var npc_name := room_npc_catalog_option.get_item_text(room_npc_catalog_option.selected)
	if not room_cfg.has("npcs"):
		room_cfg["npcs"] = []
	var npcs: Array = room_cfg["npcs"]
	var entry := {
		"instance_name": "%s_%d" % [npc_name, npcs.size() + 1],
		"npc_name": npc_name,
		"position": [0.0, 0.0, 0.0],
		"rotation": [0.0, 0.0, 0.0],
		"scale": [1.0, 1.0, 1.0]
	}
	npcs.append(entry)
	room_selection_kind = "npc"
	selected_room_npc_idx = npcs.size() - 1
	if room_items_list != null:
		room_items_list.deselect_all()
	_refresh_room_npcs_list()
	_populate_room_item_inspector()
	_rebuild_preview()
	_set_status("Placed NPC '%s' into room. Drag X/Y/Z arrows to position!" % npc_name)


func _on_duplicate_room_npc() -> void:
	var npcs: Array = room_cfg.get("npcs", [])
	if selected_room_npc_idx >= 0 and selected_room_npc_idx < npcs.size():
		var copy: Dictionary = npcs[selected_room_npc_idx].duplicate(true)
		copy["instance_name"] = "%s_copy" % str(copy.get("instance_name", "NPC"))
		var pos: Array = copy.get("position", [0.0, 0.0, 0.0])
		copy["position"] = [float(pos[0]) + 1.0, float(pos[1]), float(pos[2])]
		npcs.append(copy)
		room_selection_kind = "npc"
		selected_room_npc_idx = npcs.size() - 1
		_refresh_room_npcs_list()
		_populate_room_item_inspector()
		_rebuild_preview()


func _on_delete_room_npc() -> void:
	var npcs: Array = room_cfg.get("npcs", [])
	if selected_room_npc_idx >= 0 and selected_room_npc_idx < npcs.size():
		npcs.remove_at(selected_room_npc_idx)
		selected_room_npc_idx = clampi(selected_room_npc_idx, 0, npcs.size() - 1) if not npcs.is_empty() else -1
		_refresh_room_npcs_list()
		_populate_room_item_inspector()
		_rebuild_preview()


func _on_duplicate_room_item() -> void:
	var items: Array = room_cfg.get("items", [])
	if selected_item_idx >= 0 and selected_item_idx < items.size():
		var copy: Dictionary = items[selected_item_idx].duplicate(true)
		copy["instance_name"] = "%s_copy" % str(copy.get("instance_name", "Item"))
		var pos: Array = copy.get("position", [0.0, 0.0, 0.0])
		copy["position"] = [float(pos[0]) + 1.0, float(pos[1]), float(pos[2])]
		items.append(copy)
		selected_item_idx = items.size() - 1
		_refresh_room_items_list()
		_populate_room_item_inspector()
		_rebuild_preview()


func _on_delete_room_item() -> void:
	var items: Array = room_cfg.get("items", [])
	if selected_item_idx >= 0 and selected_item_idx < items.size():
		items.remove_at(selected_item_idx)
		selected_item_idx = clampi(selected_item_idx, 0, items.size() - 1) if not items.is_empty() else -1
		_refresh_room_items_list()
		_populate_room_item_inspector()
		_rebuild_preview()


func _on_add_room_light() -> void:
	var lights: Array = room_cfg.get("lights", [])
	lights.append({
		"name": "Light_%d" % (lights.size() + 1),
		"position": [0.0, 3.2, 0.0],
		"color": [0.85, 0.72, 0.52],
		"energy": 1.0,
		"range": 9.0
	})
	selected_light_idx = lights.size() - 1
	_refresh_room_lights_list()
	_populate_room_light_inspector()
	_rebuild_preview()


func _on_remove_room_light() -> void:
	var lights: Array = room_cfg.get("lights", [])
	if selected_light_idx >= 0 and selected_light_idx < lights.size():
		lights.remove_at(selected_light_idx)
		selected_light_idx = clampi(selected_light_idx, 0, lights.size() - 1)
		_refresh_room_lights_list()
		_populate_room_light_inspector()
		_rebuild_preview()


func _select_option_by_text(opt: OptionButton, target_text: String) -> void:
	for i in opt.item_count:
		if opt.get_item_text(i) == target_text:
			opt.selected = i
			return
	if opt.item_count > 0:
		opt.selected = 0


# Actions: Shader Editor
func _populate_shader_ui() -> void:
	_updating_ui = true
	shader_name_edit.text = current_shader_name
	_select_option_by_text(shader_saved_dropdown, current_shader_name)
	shader_env_option.selected = clampi(shader_preview_env_idx, 0, SHADER_PREVIEW_ENVS.size() - 1)
	shader_tex_option.selected = maxi(0, TEXTURE_MODES.find(shader_preview_tex_mode))
	shader_tint_picker.color = shader_preview_tint
	shader_live_chk.button_pressed = shader_live_compile
	_updating_ui = false


func _load_shader_into_editor(shader_name: String) -> void:
	var code := SimulacrumBuilder.load_shader_code(shader_name)
	if code.is_empty():
		return
	current_shader_name = shader_name
	_updating_ui = true
	if shader_name_edit != null:
		shader_name_edit.text = shader_name
	if shader_code_edit != null:
		shader_code_edit.text = code
	if shader_saved_dropdown != null:
		_select_option_by_text(shader_saved_dropdown, shader_name)
	_updating_ui = false
	if current_mode == Mode.SHADER_EDITOR:
		_apply_shader_code_to_preview()


func _on_load_selected_shader() -> void:
	if shader_saved_dropdown.selected < 0:
		return
	var s_name := shader_saved_dropdown.get_item_text(shader_saved_dropdown.selected)
	_load_shader_into_editor(s_name)
	_set_status("Loaded shader 'res://shaders/%s.gdshader'" % s_name)


func _on_new_spatial_shader() -> void:
	current_shader_name = "custom_ps1_surface"
	var template := """shader_type spatial;
render_mode skip_vertex_transform, vertex_lighting, specular_disabled;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(2.0, 2.0);
uniform vec2 snap_resolution = vec2(213.0, 120.0);
uniform float wave_speed = 2.0;
uniform float wave_amount = 0.04;

varying vec2 affine_uv;
varying float affine_w;

void vertex() {
	vec3 displaced = VERTEX;
	displaced.y += sin(TIME * wave_speed + VERTEX.x * 3.0 + VERTEX.z * 3.0) * wave_amount;

	vec4 view_pos = MODELVIEW_MATRIX * vec4(displaced, 1.0);
	vec4 clip_pos = PROJECTION_MATRIX * view_pos;

	if (clip_pos.w > 0.0001) {
		vec2 ndc = clip_pos.xy / clip_pos.w;
		clip_pos.xy = (floor(ndc * snap_resolution + 0.5) / snap_resolution) * clip_pos.w;
	}

	POSITION = clip_pos;
	VERTEX = view_pos.xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);

	vec2 scaled_uv = UV * uv_scale;
	float w = max(clip_pos.w, 0.001);
	affine_uv = scaled_uv * w;
	affine_w = w;
}

void fragment() {
	vec2 uv = affine_uv / affine_w;
	vec4 tex = texture(albedo_texture, uv);
	ALBEDO = tex.rgb * albedo_color.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
	_updating_ui = true
	shader_name_edit.text = current_shader_name
	shader_code_edit.text = template
	_updating_ui = false
	_apply_shader_code_to_preview()
	_set_status("Created new 3D spatial shader template.")


func _on_new_post_shader() -> void:
	current_shader_name = "custom_post_fx"
	var template := """shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float color_levels : hint_range(4.0, 64.0) = 24.0;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	vec3 col = texture(screen_texture, SCREEN_UV).rgb;
	float scan = sin(FRAGCOORD.y * 3.14159) * scanline_strength;
	col = clamp(col - scan, 0.0, 1.0);
	col = floor(col * color_levels + 0.5) / color_levels;
	COLOR = vec4(col, 1.0);
}
"""
	_updating_ui = true
	shader_name_edit.text = current_shader_name
	shader_code_edit.text = template
	_updating_ui = false
	_apply_shader_code_to_preview()
	_set_status("Created new post-process (canvas_item) shader template.")


func _on_save_shader() -> void:
	if shader_code_edit == null:
		return
	var saved_path := SimulacrumBuilder.save_shader_code(current_shader_name, shader_code_edit.text)
	current_shader_name = saved_path.get_file().trim_suffix(".gdshader")
	if saved_path == SimulacrumBuilder.PS1_POST_SHADER_PATH:
		_saved_post_shader = SimulacrumBuilder.load_shader_resource(saved_path)
	_refresh_saved_lists()
	_populate_shader_ui()
	_apply_shader_code_to_preview()
	_set_status("Saved shader -> %s" % saved_path)


func _update_live_shader_uniforms() -> void:
	if _live_shader_mat == null:
		return
	var tex := SimulacrumBuilder.get_procedural_texture(shader_preview_tex_mode)
	_live_shader_mat.set_shader_parameter("albedo_texture", tex)
	_live_shader_mat.set_shader_parameter("albedo_color", shader_preview_tint)
	_live_shader_mat.set_shader_parameter("uv_scale", Vector2(2.0, 2.0))
	_live_shader_mat.set_shader_parameter("snap_resolution", Vector2(213.0, 120.0))
	_live_shader_mat.set_shader_parameter("vertex_snap_enabled", true)
	_live_shader_mat.set_shader_parameter("affine_amount", 1.0)
	_live_shader_mat.set_shader_parameter("vertex_darkening_start", 4.0)
	_live_shader_mat.set_shader_parameter("vertex_darkening_end", 18.0)


func _apply_material_override_to_preview_tree(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = mat
	for child in node.get_children():
		_apply_material_override_to_preview_tree(child, mat)


func _apply_shader_code_to_preview() -> void:
	if shader_code_edit == null or _live_shader == null:
		return
	var code := shader_code_edit.text
	var is_post := code.contains("shader_type canvas_item")

	if shader_type_label != null:
		if is_post:
			shader_type_label.text = "Detected Type: canvas_item (Fullscreen Post-Process FX)"
		else:
			shader_type_label.text = "Detected Type: spatial (Applied to 3D Environment Meshes)"

	_live_shader.code = code
	_update_live_shader_uniforms()

	if current_mode != Mode.SHADER_EDITOR:
		return

	var post_mat := preview_post_rect.material as ShaderMaterial if preview_post_rect != null else null

	if is_post:
		# Clear 3D mesh material overrides so standard PS1 surfaces render underneath the post-FX shader
		for child in preview_content_holder.get_children():
			if child.name == "ShaderShowcase3D":
				var def_mat := SimulacrumBuilder.build_ps1_material({
					"texture_mode": shader_preview_tex_mode,
					"albedo_color": [shader_preview_tint.r, shader_preview_tint.g, shader_preview_tint.b, 1.0],
					"uv_scale": [2.0, 2.0]
				})
				_apply_material_override_to_preview_tree(child, def_mat)
			else:
				_apply_material_override_to_preview_tree(child, null)
		if post_mat != null:
			preview_post_rect.visible = true
			post_mat.shader = _live_shader
	else:
		if post_mat != null and _saved_post_shader != null:
			post_mat.shader = _saved_post_shader
		for child in preview_content_holder.get_children():
			_apply_material_override_to_preview_tree(child, _live_shader_mat)


# Actions: NPC Creator
func _ensure_npc_humanoid() -> Dictionary:
	if not npc_cfg.has("humanoid") or not (npc_cfg["humanoid"] is Dictionary):
		npc_cfg["humanoid"] = SimulacrumBuilder.default_npc_config()["humanoid"]
	return npc_cfg["humanoid"]


func _ensure_npc_subdict(key: String) -> Dictionary:
	if not npc_cfg.has(key) or not (npc_cfg[key] is Dictionary):
		npc_cfg[key] = SimulacrumBuilder.default_npc_config()[key]
	return npc_cfg[key]


func _current_npc_part() -> Dictionary:
	if not npc_cfg.has("parts") or not (npc_cfg["parts"] is Array) or (npc_cfg["parts"] as Array).is_empty():
		npc_cfg["parts"] = [SimulacrumBuilder.default_part_config("CreatureCore")]
	var parts: Array = npc_cfg["parts"]
	selected_npc_part_idx = clampi(selected_npc_part_idx, 0, parts.size() - 1)
	return parts[selected_npc_part_idx]


func _active_npc_material_dict() -> Dictionary:
	var arch := str(npc_cfg.get("archetype", "humanoid"))
	if arch == "custom_parts":
		var p := _current_npc_part()
		if not p.has("material") or not (p["material"] is Dictionary):
			p["material"] = SimulacrumBuilder.default_material_config()
		return p["material"]
	var h := _ensure_npc_humanoid()
	if not h.has(selected_npc_mat_slot) or not (h[selected_npc_mat_slot] is Dictionary):
		h[selected_npc_mat_slot] = SimulacrumBuilder.default_material_config()
	return h[selected_npc_mat_slot]


func _update_npc_archetype_visibility() -> void:
	var arch := str(npc_cfg.get("archetype", "humanoid"))
	if npc_humanoid_box != null:
		npc_humanoid_box.visible = (arch == "humanoid")
	if npc_custom_parts_box != null:
		npc_custom_parts_box.visible = (arch == "custom_parts")
	if npc_mat_slot_option != null:
		npc_mat_slot_option.get_parent().visible = (arch == "humanoid")
	if npc_model_path_edit != null:
		npc_model_path_edit.get_parent().visible = (arch == "custom_model")


func _refresh_npc_parts_list() -> void:
	if npc_parts_list == null:
		return
	npc_parts_list.clear()
	var parts: Array = npc_cfg.get("parts", [])
	for idx in parts.size():
		var p: Dictionary = parts[idx]
		npc_parts_list.add_item("%d: %s (%s)" % [idx + 1, str(p.get("name", "Part")), str(p.get("shape", "box"))])
	if selected_npc_part_idx >= 0 and selected_npc_part_idx < parts.size():
		npc_parts_list.select(selected_npc_part_idx)


func _populate_npc_ui() -> void:
	_updating_ui = true
	npc_id_edit.text = str(npc_cfg.get("name", "fog_wanderer"))
	npc_display_name_edit.text = str(npc_cfg.get("display_name", "Lost Survivor"))
	_select_option_by_text(npc_saved_dropdown, str(npc_cfg.get("name", "")))

	var arch := str(npc_cfg.get("archetype", "humanoid"))
	npc_archetype_option.selected = maxi(0, NPC_ARCHETYPES.find(arch))
	npc_model_path_edit.text = str(npc_cfg.get("custom_model_path", ""))

	var h := _ensure_npc_humanoid()
	npc_height_spin.value = float(h.get("height_scale", 1.0))
	npc_subdiv_spin.value = int(h.get("subdivide", 2))

	var hsz: Array = h.get("head_size", [0.28, 0.32, 0.28])
	npc_head_sz_spins[0].value = float(hsz[0])
	npc_head_sz_spins[1].value = float(hsz[1])
	npc_head_sz_spins[2].value = float(hsz[2])

	var tsz: Array = h.get("torso_size", [0.44, 0.62, 0.24])
	npc_torso_sz_spins[0].value = float(tsz[0])
	npc_torso_sz_spins[1].value = float(tsz[1])
	npc_torso_sz_spins[2].value = float(tsz[2])

	var asz: Array = h.get("arm_size", [0.14, 0.58, 0.14])
	npc_arm_sz_spins[0].value = float(asz[0])
	npc_arm_sz_spins[1].value = float(asz[1])
	npc_arm_sz_spins[2].value = float(asz[2])

	var lsz: Array = h.get("leg_size", [0.17, 0.72, 0.17])
	npc_leg_sz_spins[0].value = float(lsz[0])
	npc_leg_sz_spins[1].value = float(lsz[1])
	npc_leg_sz_spins[2].value = float(lsz[2])

	_refresh_npc_parts_list()
	var cp := _current_npc_part()
	npc_part_name_edit.text = str(cp.get("name", "CreatureCore"))
	npc_part_shape_option.selected = maxi(0, SHAPE_MODES.find(str(cp.get("shape", "box"))))
	var cpsz: Array = cp.get("size", [1.0, 1.0, 1.0])
	npc_part_sz_spins[0].value = float(cpsz[0])
	npc_part_sz_spins[1].value = float(cpsz[1])
	npc_part_sz_spins[2].value = float(cpsz[2])
	var cppos: Array = cp.get("position", [0.0, 0.0, 0.0])
	npc_part_pos_spins[0].value = float(cppos[0])
	npc_part_pos_spins[1].value = float(cppos[1])
	npc_part_pos_spins[2].value = float(cppos[2])
	var cprot: Array = cp.get("rotation", [0.0, 0.0, 0.0])
	npc_part_rot_spins[0].value = float(cprot[0])
	npc_part_rot_spins[1].value = float(cprot[1])
	npc_part_rot_spins[2].value = float(cprot[2])

	var beh := _ensure_npc_subdict("behavior")
	npc_behavior_option.selected = maxi(0, NPC_BEHAVIOR_MODES.find(str(beh.get("mode", "idle"))))
	npc_speed_spin.value = float(beh.get("walk_speed", 1.65))
	npc_detect_spin.value = float(beh.get("detection_range", 8.5))
	npc_wander_spin.value = float(beh.get("wander_radius", 4.0))

	var anim := _ensure_npc_subdict("animation")
	npc_anim_option.selected = maxi(0, NPC_ANIM_STYLES.find(str(anim.get("style", "idle_breathe"))))
	npc_anim_speed_spin.value = float(anim.get("speed", 1.0))
	npc_twitch_slider.value = float(anim.get("head_twitch", 0.30))

	var inter := _ensure_npc_subdict("interaction")
	npc_interact_chk.button_pressed = bool(inter.get("enabled", true))
	npc_prompt_edit.text = str(inter.get("prompt", "[E] Talk"))
	var d_lines: Array = inter.get("dialogue", [])
	var joined := PackedStringArray()
	for ln in d_lines:
		joined.append(str(ln))
	npc_dialogue_edit.text = "\n".join(joined)

	_updating_ui = false
	_update_npc_archetype_visibility()
	_populate_npc_material_ui()


func _populate_npc_material_ui() -> void:
	_updating_ui = true
	var slot_idx := NPC_MAT_SLOTS.find(selected_npc_mat_slot)
	npc_mat_slot_option.selected = maxi(0, slot_idx)

	var mat := _active_npc_material_dict()
	var s_path := str(mat.get("shader_path", SimulacrumBuilder.PS1_SURFACE_SHADER_PATH))
	_select_option_by_text(npc_mat_shader_option, s_path.get_file().trim_suffix(".gdshader"))

	var col: Array = mat.get("albedo_color", [0.75, 0.75, 0.75, 1.0])
	npc_mat_color.color = Color(float(col[0]), float(col[1]), float(col[2]), 1.0)
	npc_mat_tex_option.selected = maxi(0, TEXTURE_MODES.find(str(mat.get("texture_mode", "procedural_concrete"))))
	npc_mat_custom_tex_edit.text = str(mat.get("custom_texture_path", ""))
	var uvs: Array = mat.get("uv_scale", [1.5, 1.5])
	npc_mat_uv_spins[0].value = float(uvs[0])
	npc_mat_uv_spins[1].value = float(uvs[1])
	npc_mat_snap_chk.button_pressed = bool(mat.get("vertex_snap_enabled", true))
	npc_mat_affine_slider.value = float(mat.get("affine_amount", 1.0))
	_updating_ui = false


func _on_load_selected_npc() -> void:
	if npc_saved_dropdown.selected < 0:
		return
	var n_name := npc_saved_dropdown.get_item_text(npc_saved_dropdown.selected)
	var loaded := SimulacrumBuilder.load_npc_json(n_name)
	if not loaded.is_empty():
		npc_cfg = loaded
		selected_npc_part_idx = 0
		_populate_npc_ui()
		_rebuild_preview()
		_set_status("Loaded NPC '%s'" % n_name)


func _on_new_npc() -> void:
	npc_cfg = SimulacrumBuilder.default_npc_config("new_npc")
	selected_npc_part_idx = 0
	_populate_npc_ui()
	_rebuild_preview()
	_set_status("Created blank NPC config.")


func _on_save_npc() -> void:
	var res := SimulacrumBuilder.save_npc(npc_cfg)
	_refresh_saved_lists()
	_populate_npc_ui()
	_set_status("Saved NPC -> %s & %s" % [res["json_path"], res["scene_path"]])


func _on_add_npc_part() -> void:
	if not npc_cfg.has("parts") or not (npc_cfg["parts"] is Array):
		npc_cfg["parts"] = []
	var parts: Array = npc_cfg["parts"]
	var np := SimulacrumBuilder.default_part_config("Limb_%d" % (parts.size() + 1))
	np["position"] = [0.0, 0.3, 0.0]
	parts.append(np)
	selected_npc_part_idx = parts.size() - 1
	_populate_npc_ui()
	_rebuild_preview()


func _on_remove_npc_part() -> void:
	var parts: Array = npc_cfg.get("parts", [])
	if parts.size() <= 1:
		_set_status("Creature must have at least 1 mesh part.")
		return
	parts.remove_at(selected_npc_part_idx)
	selected_npc_part_idx = clampi(selected_npc_part_idx, 0, parts.size() - 1)
	_populate_npc_ui()
	_rebuild_preview()


func _set_status(msg: String) -> void:
	if status_label != null:
		status_label.text = msg + "  "


# UI Builder Helpers
func _add_header(parent: Control, title: String) -> void:
	var sep := HSeparator.new()
	parent.add_child(sep)
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_color_override("font_color", Color(0.90, 0.75, 0.48))
	parent.add_child(lbl)


func _add_labeled_line_edit(parent: Control, label_text: String, initial: String, cb: Callable) -> LineEdit:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(110, 0)
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.text = initial
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(cb)
	row.add_child(edit)
	return edit


func _add_labeled_option(parent: Control, label_text: String, items: Array[String], cb: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(110, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.clip_text = true
	for it in items:
		opt.add_item(it)
	opt.item_selected.connect(cb)
	row.add_child(opt)
	return opt


func _add_labeled_spin(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, initial: float, cb: Callable) -> SpinBox:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(125, 0)
	row.add_child(lbl)
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = step_v
	sp.value = initial
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.value_changed.connect(cb)
	row.add_child(sp)
	return sp


func _add_labeled_slider(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, initial: float, cb: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(125, 0)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = initial
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	row.add_child(sl)
	return sl


func _add_labeled_checkbox(parent: Control, label_text: String, initial: bool, cb: Callable) -> CheckBox:
	var chk := CheckBox.new()
	chk.text = label_text
	chk.button_pressed = initial
	chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chk.toggled.connect(cb)
	parent.add_child(chk)
	return chk


func _add_labeled_color(parent: Control, label_text: String, initial: Color, cb: Callable) -> ColorPickerButton:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(125, 0)
	row.add_child(lbl)
	var btn := ColorPickerButton.new()
	btn.color = initial
	btn.edit_alpha = false
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 26)
	btn.color_changed.connect(cb)
	row.add_child(btn)
	return btn


func _add_vec2_spins(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, initial: Vector2, cb: Callable) -> Array[SpinBox]:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(110, 0)
	row.add_child(lbl)

	var sx := SpinBox.new()
	sx.min_value = min_v
	sx.max_value = max_v
	sx.step = step_v
	sx.value = initial.x
	sx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sx)

	var sy := SpinBox.new()
	sy.min_value = min_v
	sy.max_value = max_v
	sy.step = step_v
	sy.value = initial.y
	sy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sy)

	var emit_vec := func(_val: float):
		cb.call(Vector2(sx.value, sy.value))
	sx.value_changed.connect(emit_vec)
	sy.value_changed.connect(emit_vec)
	return [sx, sy]


func _add_vec3_spins(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, initial: Vector3, cb: Callable) -> Array[SpinBox]:
	var lbl := Label.new()
	lbl.text = label_text
	parent.add_child(lbl)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)

	var sx := SpinBox.new()
	sx.prefix = "X:"
	sx.min_value = min_v
	sx.max_value = max_v
	sx.step = step_v
	sx.value = initial.x
	sx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sx)

	var sy := SpinBox.new()
	sy.prefix = "Y:"
	sy.min_value = min_v
	sy.max_value = max_v
	sy.step = step_v
	sy.value = initial.y
	sy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sy)

	var sz := SpinBox.new()
	sz.prefix = "Z:"
	sz.min_value = min_v
	sz.max_value = max_v
	sz.step = step_v
	sz.value = initial.z
	sz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sz)

	var emit_vec := func(_val: float):
		cb.call(Vector3(sx.value, sy.value, sz.value))
	sx.value_changed.connect(emit_vec)
	sy.value_changed.connect(emit_vec)
	sz.value_changed.connect(emit_vec)
	return [sx, sy, sz]
