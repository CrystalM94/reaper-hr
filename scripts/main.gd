extends Node

const Souls = preload("res://scripts/souls.gd")
const MAX_NIGHTS := 3
const PIXEL_SHRINK := 3

enum S { TITLE, LOOK, DIALOG, COMPUTER, CONFIRM, BUSY, NEWS, END, PAUSE }

var state := S.TITLE
var rng := RandomNumberGenerator.new()
var night := 0
var darkness := 0.0
var souls: Array = []
var history: Array = []
var phone_ringing := false
var files_ready := false
var picked := -1
var yaw := 0.0
var pitch := -8.0
var hover_id := ""
var dialog_lines: Array = []
var dialog_i := 0
var type_t := 0.0
var lamp_on := true

var world: Node3D
var cam: Camera3D
var phone_handset: Node3D
var screen_mat: StandardMaterial3D
var screen_light: OmniLight3D
var lamp_light: OmniLight3D
var sky_mat: StandardMaterial3D
var town_lights: Array = []
var clock_min_hand: Node3D
var clock_hr_hand: Node3D

var ui: CanvasLayer
var fade: ColorRect
var hud: Control
var night_label: Label
var dark_bar: ProgressBar
var crosshair: Label
var prompt: Label
var toast: Label
var big_label: Label
var dialog_panel: PanelContainer
var dialog_name: Label
var dialog_text: Label
var title_panel: Control
var computer_panel: Control
var cards_box: HBoxContainer
var confirm_panel: PanelContainer
var confirm_label: Label
var confirm_yes: Button
var news_panel: Control
var news_box: VBoxContainer
var end_panel: Control
var end_box: VBoxContainer
var pause_panel: Control

var sfx := {}
var ring_player: AudioStreamPlayer

func _ready() -> void:
	rng.randomize()
	_setup_inputs()
	_load_sfx()
	_build_world()
	_build_ui()
	_show_title()
	if OS.get_cmdline_user_args().has("--autotest"):
		var t = load("res://tools/autotest.gd").new()
		t.main = self
		add_child(t)

# ---------------------------------------------------------------- input / sound

func _add_action(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in events:
		InputMap.action_add_event(action, e)

func _setup_inputs() -> void:
	var mb := InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT
	var ke := InputEventKey.new(); ke.physical_keycode = KEY_E
	var ksp := InputEventKey.new(); ksp.physical_keycode = KEY_SPACE
	var ja := InputEventJoypadButton.new(); ja.button_index = JOY_BUTTON_A
	_add_action("interact", [mb, ke, ksp, ja])
	var esc := InputEventKey.new(); esc.physical_keycode = KEY_ESCAPE
	var js := InputEventJoypadButton.new(); js.button_index = JOY_BUTTON_START
	_add_action("pause", [esc, js])
	var jb := InputEventJoypadButton.new(); jb.button_index = JOY_BUTTON_B
	var kq := InputEventKey.new(); kq.physical_keycode = KEY_BACKSPACE
	_add_action("back", [jb, kq])

func _load_sfx() -> void:
	for n in ["ring", "pickup", "hum", "reap", "beep", "tick", "paper", "dread"]:
		sfx[n] = load("res://assets/sfx/%s.wav" % n)
	var hum: AudioStreamWAV = sfx["hum"]
	hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum.loop_end = int(hum.get_length() * hum.mix_rate)
	var ring: AudioStreamWAV = sfx["ring"]
	ring.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ring.loop_end = int(ring.get_length() * ring.mix_rate)
	var amb := AudioStreamPlayer.new(); amb.stream = hum; amb.volume_db = -8; add_child(amb); amb.play()
	ring_player = AudioStreamPlayer.new(); ring_player.stream = ring; ring_player.volume_db = -4; add_child(ring_player)

func play(n: String, vol := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = sfx[n]; p.volume_db = vol
	add_child(p); p.play()
	p.finished.connect(p.queue_free)

# ---------------------------------------------------------------- world

func _mat(color: Color, emissive := false, gritty := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if emissive:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif gritty:
		m.albedo_texture = _noise_tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.5, 1.5, 1.5)
	return m

var _noise_tex: NoiseTexture2D

func _box(parent: Node, size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, emissive := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

func _cyl(parent: Node, top: float, bottom: float, h: float, pos: Vector3, color: Color, rot := Vector3.ZERO, emissive := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = top; cm.bottom_radius = bottom; cm.height = h; cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

func _hotspot(id: String, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	body.set_meta("id", id)
	world.add_child(body)

func _label3d(text: String, pos: Vector3, size: int, color: Color, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text; l.font_size = size; l.pixel_size = 0.002; l.modulate = color
	l.position = pos; l.rotation_degrees = rot
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	world.add_child(l)
	return l

func _build_world() -> void:
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.width = 64; _noise_tex.height = 64
	var fn := FastNoiseLite.new(); fn.frequency = 0.12
	_noise_tex.noise = fn
	_noise_tex.color_ramp = Gradient.new()
	_noise_tex.color_ramp.set_color(0, Color(0.55, 0.55, 0.55))
	_noise_tex.color_ramp.set_color(1, Color(1, 1, 1))

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = PIXEL_SHRINK
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var sv := SubViewport.new()
	sv.msaa_3d = Viewport.MSAA_DISABLED
	svc.add_child(sv)
	world = Node3D.new()
	sv.add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.25, 0.4)
	env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.03, 0.06)
	env.fog_density = 0.04
	var we := WorldEnvironment.new(); we.environment = env
	world.add_child(we)

	cam = Camera3D.new()
	cam.position = Vector3(0, 1.22, 0.1)
	cam.fov = 70
	cam.near = 0.05
	world.add_child(cam)

	var wall_c := Color(0.22, 0.2, 0.24)
	# room: x -2..2, z -2..1.6, y 0..2.6
	_box(world, Vector3(4.2, 0.1, 3.8), Vector3(0, -0.05, -0.2), Color(0.16, 0.11, 0.09))
	_box(world, Vector3(4.2, 0.1, 3.8), Vector3(0, 2.65, -0.2), Color(0.12, 0.12, 0.13))
	_box(world, Vector3(4.2, 2.7, 0.1), Vector3(0, 1.3, -2.05), wall_c)
	_box(world, Vector3(4.2, 2.7, 0.1), Vector3(0, 1.3, 1.65), wall_c)
	_box(world, Vector3(0.1, 2.7, 3.8), Vector3(2.05, 1.3, -0.2), wall_c)
	# left wall with window (z -1.4..-0.2, y 1.0..2.0)
	var lx := -2.05
	_box(world, Vector3(0.1, 1.0, 3.8), Vector3(lx, 0.5, -0.2), wall_c)
	_box(world, Vector3(0.1, 0.7, 3.8), Vector3(lx, 2.35, -0.2), wall_c)
	_box(world, Vector3(0.1, 1.0, 0.6), Vector3(lx, 1.5, -1.8), wall_c)
	_box(world, Vector3(0.1, 1.0, 1.8), Vector3(lx, 1.5, 0.7), wall_c)
	var frame_c := Color(0.1, 0.07, 0.05)
	_box(world, Vector3(0.14, 0.06, 1.26), Vector3(lx, 1.0, -0.8), frame_c)
	_box(world, Vector3(0.14, 0.06, 1.26), Vector3(lx, 2.0, -0.8), frame_c)
	_box(world, Vector3(0.14, 1.0, 0.04), Vector3(lx, 1.5, -0.8), frame_c)
	_box(world, Vector3(0.14, 0.04, 1.2), Vector3(lx, 1.5, -0.8), frame_c)
	_hotspot("window", Vector3(0.2, 1.0, 1.2), Vector3(lx, 1.5, -0.8))
	# outside: sky, moon, town
	var sky := MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = Vector2(60, 30); sky.mesh = sq
	sky_mat = _mat(Color(0.05, 0.06, 0.14), true); sky.material_override = sky_mat
	sky.position = Vector3(-25, 6, -1); sky.rotation_degrees = Vector3(0, 90, 0)
	world.add_child(sky)
	var moon := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.2; sm.height = 2.4; moon.mesh = sm
	moon.material_override = _mat(Color(0.9, 0.9, 0.75), true); moon.position = Vector3(-22, 7, -4)
	world.add_child(moon)
	for i in 14:
		var bx := -7.0 - rng.randf() * 8.0
		var bz := -9.0 + i * 1.4 + rng.randf() * 0.4
		var bh := 1.5 + rng.randf() * 5.0
		var bw := 0.8 + rng.randf() * 0.6
		_box(world, Vector3(1.2, bh, bw), Vector3(bx, bh / 2.0 - 1.0, bz), Color(0.03, 0.03, 0.05), Vector3.ZERO, true)
		var rows := int(bh / 0.6)
		for r in rows:
			for c in 2:
				if rng.randf() < 0.55:
					var wl := _box(world, Vector3(0.02, 0.18, 0.14), Vector3(bx + 0.61, -0.6 + r * 0.6 + 0.3, bz - bw / 4.0 + c * bw / 2.0), Color(1.0, 0.8, 0.4), Vector3.ZERO, true)
					town_lights.append(wl)
	town_lights.shuffle()
	var moonlight := DirectionalLight3D.new()
	moonlight.light_color = Color(0.5, 0.55, 0.9); moonlight.light_energy = 0.35
	moonlight.rotation_degrees = Vector3(-35, -70, 0); moonlight.shadow_enabled = true
	world.add_child(moonlight)

	# desk
	var wood := Color(0.28, 0.17, 0.1)
	_box(world, Vector3(1.9, 0.06, 0.95), Vector3(0, 0.75, -0.85), wood)
	for p in [Vector3(-0.88, 0.37, -0.42), Vector3(0.88, 0.37, -0.42), Vector3(-0.88, 0.37, -1.28), Vector3(0.88, 0.37, -1.28)]:
		_box(world, Vector3(0.06, 0.74, 0.06), p, wood.darkened(0.3))
	_box(world, Vector3(0.5, 0.6, 0.85), Vector3(0.65, 0.42, -0.85), wood.darkened(0.15))
	# CRT
	var crt_c := Color(0.62, 0.6, 0.52)
	_box(world, Vector3(0.56, 0.46, 0.5), Vector3(0, 1.02, -1.02), crt_c)
	_box(world, Vector3(0.4, 0.34, 0.25), Vector3(0, 1.0, -1.38), crt_c.darkened(0.1))
	_box(world, Vector3(0.3, 0.04, 0.3), Vector3(0, 0.8, -1.02), crt_c.darkened(0.2))
	var scr := MeshInstance3D.new(); var scq := QuadMesh.new(); scq.size = Vector2(0.44, 0.34); scr.mesh = scq
	screen_mat = _mat(Color(0.02, 0.08, 0.04), true); scr.material_override = screen_mat
	scr.position = Vector3(0, 1.03, -0.765); world.add_child(scr)
	screen_light = OmniLight3D.new(); screen_light.light_color = Color(0.3, 1.0, 0.5); screen_light.light_energy = 0.15
	screen_light.omni_range = 1.6; screen_light.position = Vector3(0, 1.03, -0.6); world.add_child(screen_light)
	_hotspot("computer", Vector3(0.6, 0.5, 0.55), Vector3(0, 1.02, -1.0))
	_box(world, Vector3(0.48, 0.03, 0.16), Vector3(0, 0.795, -0.55), crt_c.darkened(0.15))
	# phone
	var ph := Node3D.new(); ph.position = Vector3(0.6, 0.78, -0.72); world.add_child(ph)
	_box(ph, Vector3(0.24, 0.08, 0.2), Vector3(0, 0.04, 0), Color(0.35, 0.03, 0.03))
	_cyl(ph, 0.06, 0.06, 0.01, Vector3(0, 0.085, 0.03), Color(0.85, 0.82, 0.7))
	phone_handset = Node3D.new(); phone_handset.position = Vector3(0, 0.11, -0.03); ph.add_child(phone_handset)
	_box(phone_handset, Vector3(0.26, 0.04, 0.06), Vector3.ZERO, Color(0.3, 0.02, 0.02))
	_box(phone_handset, Vector3(0.06, 0.05, 0.08), Vector3(-0.11, -0.02, 0), Color(0.3, 0.02, 0.02))
	_box(phone_handset, Vector3(0.06, 0.05, 0.08), Vector3(0.11, -0.02, 0), Color(0.3, 0.02, 0.02))
	_hotspot("phone", Vector3(0.3, 0.2, 0.26), Vector3(0.6, 0.86, -0.72))
	# lamp
	_cyl(world, 0.08, 0.1, 0.03, Vector3(-0.68, 0.795, -1.0), Color(0.1, 0.1, 0.1))
	_cyl(world, 0.012, 0.012, 0.42, Vector3(-0.68, 1.0, -1.0), Color(0.15, 0.15, 0.15))
	_cyl(world, 0.05, 0.16, 0.16, Vector3(-0.64, 1.2, -0.95), Color(0.12, 0.25, 0.12), Vector3(20, 0, -15))
	lamp_light = OmniLight3D.new(); lamp_light.light_color = Color(1.0, 0.75, 0.45); lamp_light.light_energy = 1.1
	lamp_light.omni_range = 3.2; lamp_light.shadow_enabled = true; lamp_light.position = Vector3(-0.6, 1.1, -0.85)
	world.add_child(lamp_light)
	_hotspot("lamp", Vector3(0.3, 0.5, 0.3), Vector3(-0.66, 1.0, -0.97))
	# desk clutter
	for i in 5:
		_box(world, Vector3(0.22, 0.012, 0.3), Vector3(-0.38 + rng.randf() * 0.02, 0.79 + i * 0.012, -0.62), Color(0.85, 0.83, 0.75), Vector3(0, rng.randf_range(-12, 12), 0))
	_label3d("DECEASED", Vector3(-0.38, 0.86, -0.62), 24, Color(0.6, 0.05, 0.05), Vector3(-90, 0, 0))
	_cyl(world, 0.04, 0.035, 0.1, Vector3(0.28, 0.83, -0.5), Color(0.1, 0.1, 0.12))
	_label3d("WORLD'S OKAYEST\nREAPER", Vector3(0.28, 0.84, -0.459), 9, Color(0.9, 0.9, 0.9))
	# clock
	_cyl(world, 0.2, 0.2, 0.04, Vector3(0.9, 2.05, -1.98), Color(0.85, 0.82, 0.72), Vector3(90, 0, 0))
	var hub := Node3D.new(); hub.position = Vector3(0.9, 2.05, -1.95); world.add_child(hub)
	clock_min_hand = Node3D.new(); hub.add_child(clock_min_hand)
	_box(clock_min_hand, Vector3(0.012, 0.16, 0.01), Vector3(0, 0.08, 0), Color(0.05, 0.05, 0.05))
	clock_hr_hand = Node3D.new(); hub.add_child(clock_hr_hand)
	_box(clock_hr_hand, Vector3(0.018, 0.1, 0.01), Vector3(0, 0.05, 0), Color(0.05, 0.05, 0.05))
	_hotspot("clock", Vector3(0.45, 0.45, 0.1), Vector3(0.9, 2.05, -1.97))
	# poster
	_box(world, Vector3(0.7, 0.9, 0.02), Vector3(-0.9, 1.75, -1.99), Color(0.08, 0.08, 0.1))
	_label3d("REAPER HR", Vector3(-0.9, 2.08, -1.975), 40, Color(0.75, 0.1, 0.1))
	_label3d("ONE SOUL\nA NIGHT.", Vector3(-0.9, 1.8, -1.975), 48, Color(0.9, 0.88, 0.8))
	_label3d("Choose who stays.", Vector3(-0.9, 1.42, -1.975), 22, Color(0.6, 0.6, 0.6))
	_hotspot("poster", Vector3(0.7, 0.9, 0.1), Vector3(-0.9, 1.75, -1.98))
	# filing cabinet
	_box(world, Vector3(0.5, 1.3, 0.6), Vector3(1.7, 0.65, -0.5), Color(0.3, 0.32, 0.3))
	for i in 4:
		_box(world, Vector3(0.02, 0.26, 0.5), Vector3(1.44, 0.2 + i * 0.31, -0.5), Color(0.24, 0.26, 0.24))
		_box(world, Vector3(0.03, 0.03, 0.14), Vector3(1.43, 0.25 + i * 0.31, -0.5), Color(0.7, 0.7, 0.65))
	_hotspot("cabinet", Vector3(0.5, 1.3, 0.6), Vector3(1.7, 0.65, -0.5))
	# scythe
	var sc := Node3D.new(); sc.position = Vector3(1.75, 0, -1.75); sc.rotation_degrees = Vector3(0, -30, 8); world.add_child(sc)
	_cyl(sc, 0.02, 0.025, 2.0, Vector3(0, 1.0, 0), Color(0.22, 0.14, 0.08))
	_box(sc, Vector3(0.06, 0.04, 0.5), Vector3(0, 1.95, -0.25), Color(0.6, 0.62, 0.65), Vector3(10, 0, 0))
	_box(sc, Vector3(0.05, 0.035, 0.35), Vector3(0, 1.86, -0.62), Color(0.6, 0.62, 0.65), Vector3(-30, 0, 0))
	_hotspot("scythe", Vector3(0.3, 2.0, 0.6), Vector3(1.75, 1.0, -1.85))
	# chair back (visible when looking down/behind)
	_box(world, Vector3(0.5, 0.05, 0.5), Vector3(0, 0.48, 0.35), Color(0.08, 0.08, 0.08))
	# door behind
	_box(world, Vector3(0.9, 2.0, 0.04), Vector3(-1.0, 1.0, 1.6), Color(0.2, 0.12, 0.07))
	_label3d("EXIT", Vector3(-1.0, 2.2, 1.58), 30, Color(0.2, 0.9, 0.3), Vector3(0, 180, 0))
	_update_town()

func _update_town() -> void:
	var lit := int(round(town_lights.size() * clamp(1.0 - darkness / 100.0, 0.0, 1.0)))
	for i in town_lights.size():
		town_lights[i].visible = i < lit
	sky_mat.albedo_color = Color(0.05, 0.06, 0.14).lerp(Color(0.25, 0.02, 0.03), darkness / 100.0)

# ---------------------------------------------------------------- UI

func _style(bg: Color, border: Color, bw := 2, radius := 0, pad := 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(bw); sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad; sb.content_margin_right = pad; sb.content_margin_top = pad; sb.content_margin_bottom = pad
	return sb

func _lbl(text: String, size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(text: String, cb: Callable, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _style(Color(0.08, 0.02, 0.02), Color(0.45, 0.08, 0.08), 2, 2, 12))
	b.add_theme_stylebox_override("hover", _style(Color(0.25, 0.03, 0.03), Color(0.9, 0.2, 0.2), 2, 2, 12))
	b.add_theme_stylebox_override("focus", _style(Color(0.25, 0.03, 0.03), Color(1, 0.85, 0.85), 3, 2, 12))
	b.add_theme_stylebox_override("pressed", _style(Color(0.4, 0.05, 0.05), Color(1, 0.3, 0.3), 2, 2, 12))
	b.add_theme_color_override("font_color", Color(0.95, 0.85, 0.8))
	b.pressed.connect(cb)
	return b

func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	hud = _full(Control.new()); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(hud)
	night_label = _lbl("", 22, Color(0.85, 0.8, 0.75), HORIZONTAL_ALIGNMENT_LEFT, false)
	night_label.position = Vector2(24, 18); hud.add_child(night_label)
	var dbox := VBoxContainer.new(); dbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dbox.position = Vector2(-284, 16); dbox.custom_minimum_size = Vector2(260, 0); dbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dbox)
	dbox.add_child(_lbl("TOWN DARKNESS", 16, Color(0.8, 0.3, 0.3), HORIZONTAL_ALIGNMENT_RIGHT))
	dark_bar = _make_dark_bar(); dbox.add_child(dark_bar)
	crosshair = _lbl("·", 32, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	crosshair.set_anchors_preset(Control.PRESET_CENTER); crosshair.position = Vector2(-20, -24); crosshair.size = Vector2(40, 40)
	hud.add_child(crosshair)
	prompt = _lbl("", 20, Color(1, 0.9, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	prompt.set_anchors_preset(Control.PRESET_CENTER); prompt.position = Vector2(-300, 24); prompt.size = Vector2(600, 30)
	hud.add_child(prompt)
	toast = _lbl("", 20, Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); toast.position = Vector2(-450, -90); toast.size = Vector2(900, 60)
	hud.add_child(toast)

	dialog_panel = PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0.85), Color(0.5, 0.1, 0.1), 2, 4, 20))
	dialog_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialog_panel.position = Vector2(-420, -200); dialog_panel.custom_minimum_size = Vector2(840, 150)
	var dv := VBoxContainer.new(); dialog_panel.add_child(dv)
	dialog_name = _lbl("MARGE — DISPATCH", 18, Color(0.9, 0.3, 0.3)); dv.add_child(dialog_name)
	dialog_text = _lbl("", 24, Color(0.95, 0.92, 0.85)); dialog_text.custom_minimum_size = Vector2(800, 70); dv.add_child(dialog_text)
	dv.add_child(_lbl("[Click / E / A] continue", 14, Color(0.5, 0.5, 0.5), HORIZONTAL_ALIGNMENT_RIGHT))
	dialog_panel.visible = false
	ui.add_child(dialog_panel)

	big_label = _lbl("", 54, Color(0.9, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	_full(big_label); big_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui.add_child(big_label)

	# computer
	computer_panel = _full(ColorRect.new()); computer_panel.color = Color(0.0, 0.03, 0.01, 0.97)
	computer_panel.visible = false; ui.add_child(computer_panel)
	var cv := VBoxContainer.new(); _full(cv); cv.add_theme_constant_override("separation", 14)
	var cm := MarginContainer.new(); _full(cm)
	for side in ["left", "right", "top", "bottom"]:
		cm.add_theme_constant_override("margin_" + side, 40)
	computer_panel.add_child(cm); cm.add_child(cv)
	cv.add_child(_lbl("REAPER HR // SOUL ALLOCATION TERMINAL v6.66", 22, Color(0.3, 1, 0.5)))
	cv.add_child(_lbl("Tonight's cases. Select ONE soul to reap. The rest stay in Hollow Creek.", 18, Color(0.2, 0.7, 0.35)))
	cards_box = HBoxContainer.new(); cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_box.add_theme_constant_override("separation", 24); cv.add_child(cards_box)
	cv.add_child(_lbl("[Mouse / Arrows / D-pad] browse    [Click / Enter / A] select    [Esc / B] step away", 15, Color(0.2, 0.55, 0.3), HORIZONTAL_ALIGNMENT_CENTER))

	confirm_panel = PanelContainer.new()
	confirm_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0, 0, 0.97), Color(0.9, 0.15, 0.15), 3, 4, 28))
	confirm_panel.set_anchors_preset(Control.PRESET_CENTER); confirm_panel.position = Vector2(-300, -110); confirm_panel.custom_minimum_size = Vector2(600, 220)
	var cpv := VBoxContainer.new(); cpv.add_theme_constant_override("separation", 20); confirm_panel.add_child(cpv)
	confirm_label = _lbl("", 26, Color(1, 0.9, 0.85), HORIZONTAL_ALIGNMENT_CENTER); cpv.add_child(confirm_label)
	cpv.add_child(_lbl("This cannot be undone.", 16, Color(0.7, 0.4, 0.4), HORIZONTAL_ALIGNMENT_CENTER))
	var ch := HBoxContainer.new(); ch.alignment = BoxContainer.ALIGNMENT_CENTER; ch.add_theme_constant_override("separation", 30); cpv.add_child(ch)
	confirm_yes = _btn("  REAP  ", _do_reap); ch.add_child(confirm_yes)
	ch.add_child(_btn("  BACK  ", _cancel_confirm))
	confirm_panel.visible = false; ui.add_child(confirm_panel)

	# newspaper
	news_panel = _full(ColorRect.new()); news_panel.color = Color(0, 0, 0, 0.92); news_panel.visible = false; ui.add_child(news_panel)
	var np := PanelContainer.new()
	np.add_theme_stylebox_override("panel", _style(Color(0.88, 0.85, 0.76), Color(0.3, 0.28, 0.24), 2, 0, 30))
	np.set_anchors_preset(Control.PRESET_CENTER); np.position = Vector2(-430, -330); np.custom_minimum_size = Vector2(860, 660)
	news_panel.add_child(np)
	news_box = VBoxContainer.new(); news_box.add_theme_constant_override("separation", 8); np.add_child(news_box)

	# end
	end_panel = _full(ColorRect.new()); end_panel.color = Color(0.02, 0, 0, 0.97); end_panel.visible = false; ui.add_child(end_panel)
	var em := CenterContainer.new(); _full(em); end_panel.add_child(em)
	end_box = VBoxContainer.new(); end_box.custom_minimum_size = Vector2(820, 0); end_box.add_theme_constant_override("separation", 12); em.add_child(end_box)

	# title
	title_panel = _full(ColorRect.new()); title_panel.color = Color(0, 0, 0, 0.75); ui.add_child(title_panel)
	var tc := CenterContainer.new(); _full(tc); title_panel.add_child(tc)
	var tv := VBoxContainer.new(); tv.custom_minimum_size = Vector2(900, 0); tv.add_theme_constant_override("separation", 18); tc.add_child(tv)
	tv.add_child(_lbl("REAPER HR", 96, Color(0.8, 0.08, 0.08), HORIZONTAL_ALIGNMENT_CENTER))
	tv.add_child(_lbl("One soul a night. Choose who stays.", 26, Color(0.85, 0.8, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	tv.add_child(_lbl(" ", 10))
	var tb := _btn("   CLOCK IN   ", _start_game, 28); tb.name = "ClockIn"
	var tbc := CenterContainer.new(); tbc.add_child(tb); tv.add_child(tbc)
	tv.add_child(_lbl("Mouse + keyboard or controller.  Look around, interact with E / Click / A.", 16, Color(0.5, 0.5, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
	tv.add_child(_lbl("DEMO — 3 nights", 14, Color(0.4, 0.4, 0.4), HORIZONTAL_ALIGNMENT_CENTER))

	# pause
	pause_panel = _full(ColorRect.new()); pause_panel.color = Color(0, 0, 0, 0.7); pause_panel.visible = false; ui.add_child(pause_panel)
	var pc := CenterContainer.new(); _full(pc); pause_panel.add_child(pc)
	var pv := VBoxContainer.new(); pv.custom_minimum_size = Vector2(400, 0); pv.add_theme_constant_override("separation", 16); pc.add_child(pv)
	pv.add_child(_lbl("ON BREAK", 48, Color(0.85, 0.8, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	var rb := _btn("  BACK TO WORK  ", _resume); rb.name = "Resume"; pv.add_child(rb)
	if OS.get_name() != "Web":
		pv.add_child(_btn("  QUIT  ", func(): get_tree().quit()))

	fade = _full(ColorRect.new()); fade.color = Color.BLACK; fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0; ui.add_child(fade)

func _make_dark_bar() -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0; pb.max_value = 100; pb.show_percentage = false
	pb.custom_minimum_size = Vector2(260, 16)
	pb.add_theme_stylebox_override("background", _style(Color(0.1, 0.1, 0.1, 0.8), Color(0.4, 0.4, 0.4), 1, 0, 0))
	pb.add_theme_stylebox_override("fill", _style(Color(0.6, 0.05, 0.05), Color(0.9, 0.2, 0.2), 1, 0, 0))
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb

func _clear(c: Node) -> void:
	for ch in c.get_children():
		ch.queue_free()

func _focus_later(c: Control) -> void:
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(c) and c.is_visible_in_tree():
		c.grab_focus()

func _toast(text: String, secs := 3.0) -> void:
	toast.text = text
	var my := text
	await get_tree().create_timer(secs).timeout
	if toast.text == my:
		toast.text = ""

func _fade_to(a: float, t := 0.8) -> void:
	var tw := create_tween(); tw.tween_property(fade, "modulate:a", a, t)
	await tw.finished

# ---------------------------------------------------------------- flow

func _show_title() -> void:
	state = S.TITLE
	hud.visible = false
	title_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_focus_later(title_panel.find_child("ClockIn", true, false))

func _start_game() -> void:
	night = 0; darkness = 0.0; history.clear()
	dark_bar.value = 0
	_update_town()
	title_panel.visible = false
	end_panel.visible = false
	await _fade_to(1.0, 0.5)
	_start_night()

func _clock_text() -> String:
	return "NIGHT %d   ·   11:%02d PM" % [night, 47 + (6 if files_ready else 0)]

func _start_night() -> void:
	night += 1
	souls = Souls.generate(night, rng)
	phone_ringing = false; files_ready = false; picked = -1
	_set_screen(false)
	yaw = 0.0; pitch = -8.0
	night_label.text = _clock_text()
	big_label.text = "NIGHT %d" % night
	big_label.modulate.a = 1.0
	state = S.BUSY
	await get_tree().create_timer(1.4).timeout
	var tw := create_tween(); tw.tween_property(big_label, "modulate:a", 0.0, 1.0)
	await _fade_to(0.0, 1.2)
	hud.visible = true
	state = S.LOOK
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if night == 1:
		_toast("Look around with the mouse or right stick.", 4.0)
	await get_tree().create_timer(3.5).timeout
	if state != S.END and night >= 1 and not files_ready:
		phone_ringing = true
		ring_player.play()
		_toast("The phone is ringing.", 3.0)

func _set_screen(on: bool) -> void:
	screen_mat.albedo_color = Color(0.2, 0.9, 0.4) if on else Color(0.02, 0.08, 0.04)
	screen_light.light_energy = 0.7 if on else 0.15

func _dispatch_lines() -> Array:
	var d := darkness
	match night:
		1:
			return ["Reaper's office? Hey hon, it's Marge from Dispatch.",
				"Welcome to your first shift. The job's simple: one soul a night.",
				"I've got three names on the list tonight. You only get to take one.",
				"The two you leave behind... well. That's Hollow Creek's problem. And yours.",
				"I sent you the case files. Go ahead and take a look. Choose wisely, sweetie."]
		2:
			var l := ["Marge again. You see the morning paper?"]
			if d > 30:
				l.append("Corporate saw it too. The town's getting dark, hon. People are noticing.")
			else:
				l.append("Not bad for a rookie. Corporate's almost smiling.")
			l.append_array(["Tonight's a nasty batch. No easy calls, I'm afraid.",
				"Case files are on your computer. Don't overthink it. Actually... do."])
			return l
		_:
			var l2 := ["It's Marge. Last shift before your performance review."]
			if d > 55:
				l2.append("I'm not gonna sugarcoat it, hon. Hollow Creek's on the edge.")
			else:
				l2.append("You're doing alright. Let's keep the lights on out there.")
			l2.append("Files are sent. Make it count.")
			return l2

func _interact(id: String) -> void:
	match id:
		"phone":
			if phone_ringing:
				phone_ringing = false
				ring_player.stop()
				play("pickup")
				_start_dialog(_dispatch_lines())
			elif files_ready:
				_toast("Dial tone. Marge already hung up.")
			else:
				_toast("Dial tone. Nobody's calling... yet.")
		"computer":
			if files_ready:
				_open_computer()
			else:
				_toast("NO NEW CASES. Screensaver: a skull, bouncing.")
		"lamp":
			lamp_on = not lamp_on
			lamp_light.visible = lamp_on
			play("tick", -6)
		"window":
			var lit := 0
			for l in town_lights:
				if l.visible: lit += 1
			_toast("Hollow Creek. %d lights still on." % lit)
		"clock":
			_toast("Almost midnight. It's always almost midnight here.")
		"poster":
			_toast("'ONE SOUL A NIGHT.' Corporate printed 10,000 of these.")
		"cabinet":
			_toast("Locked. A label reads: SOULS — PENDING REVIEW.")
		"scythe":
			_toast("Company-issued. Never been sharpened. Mostly decorative now.")

func _start_dialog(lines: Array) -> void:
	dialog_lines = lines; dialog_i = 0
	state = S.DIALOG
	dialog_panel.visible = true
	prompt.text = ""
	_show_line()

func _show_line() -> void:
	dialog_text.text = dialog_lines[dialog_i]
	dialog_text.visible_characters = 0
	type_t = 0.0

func _advance_dialog() -> void:
	if dialog_text.visible_characters < dialog_text.text.length() and dialog_text.visible_characters != -1:
		dialog_text.visible_characters = -1
		return
	dialog_i += 1
	if dialog_i >= dialog_lines.size():
		dialog_panel.visible = false
		state = S.LOOK
		files_ready = true
		_set_screen(true)
		night_label.text = _clock_text()
		play("pickup", -6)
		await get_tree().create_timer(0.4).timeout
		play("beep", -4)
		_toast("New files received. Check the computer.", 4.0)
	else:
		_show_line()

func _open_computer() -> void:
	state = S.COMPUTER
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	play("beep", -10)
	_clear(cards_box)
	var first: Button
	for i in souls.size():
		var s: Dictionary = souls[i]
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", _style(Color(0, 0.08, 0.03), Color(0.1, 0.5, 0.2), 2, 2, 0))
		b.add_theme_stylebox_override("hover", _style(Color(0, 0.16, 0.06), Color(0.4, 1, 0.5), 3, 2, 0))
		b.add_theme_stylebox_override("focus", _style(Color(0, 0.16, 0.06), Color(0.6, 1, 0.7), 3, 2, 0))
		b.add_theme_stylebox_override("pressed", _style(Color(0.1, 0.25, 0.1), Color(0.6, 1, 0.7), 3, 2, 0))
		b.pressed.connect(_pick.bind(i))
		var m := MarginContainer.new(); _full(m); m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["left", "right", "top", "bottom"]:
			m.add_theme_constant_override("margin_" + side, 20)
		var v := VBoxContainer.new(); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 8)
		m.add_child(v); b.add_child(m)
		var g := Color(0.35, 1, 0.5)
		v.add_child(_lbl("CASE #%d" % s["case"], 15, Color(0.2, 0.6, 0.3)))
		v.add_child(_lbl(s["name"].to_upper(), 30, g))
		v.add_child(_lbl("Age %d  ·  %s" % [s["age"], s["occ"]], 17, Color(0.3, 0.8, 0.45)))
		v.add_child(_lbl("FLAG: " + s["label"], 22, Color(1, 0.35, 0.3)))
		v.add_child(_lbl("—— FIELD NOTES ——", 15, Color(0.2, 0.6, 0.3)))
		for n in s["notes"]:
			v.add_child(_lbl("> " + n, 18, g))
		cards_box.add_child(b)
		if i == 0: first = b
	computer_panel.visible = true
	_focus_later(first)

func _close_computer() -> void:
	computer_panel.visible = false
	confirm_panel.visible = false
	hud.visible = true
	state = S.LOOK
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _pick(i: int) -> void:
	if state != S.COMPUTER: return
	picked = i
	state = S.CONFIRM
	confirm_label.text = "Reap %s?" % souls[i]["name"]
	confirm_panel.visible = true
	play("tick")
	_focus_later(confirm_yes)

func _cancel_confirm() -> void:
	confirm_panel.visible = false
	state = S.COMPUTER
	_focus_later(cards_box.get_child(picked) as Control)

func _do_reap() -> void:
	if state != S.CONFIRM: return
	state = S.BUSY
	confirm_panel.visible = false
	play("reap")
	await _fade_to(1.0, 0.6)
	computer_panel.visible = false
	hud.visible = false
	big_label.text = "Soul collected."
	big_label.modulate.a = 1.0
	await get_tree().create_timer(2.0).timeout
	big_label.modulate.a = 0.0
	_morning()

func _morning() -> void:
	var reaped: Dictionary = souls[picked]
	var spared: Array = []
	var best := 0
	for i in souls.size():
		best = max(best, souls[i]["harm"])
		if i != picked: spared.append(souls[i])
	spared.sort_custom(func(a, b): return a["harm"] > b["harm"])
	var spared_harm := 0
	for s in spared: spared_harm += s["harm"]
	var before := darkness
	var delta: float = max(spared_harm * 2.2 - 5.0, 1.0)
	darkness = min(100.0, darkness + delta)
	history.append({"night": night, "reaped": reaped, "best": best, "delta": delta})

	_clear(news_box)
	var ink := Color(0.1, 0.09, 0.08)
	news_box.add_child(_lbl("THE HOLLOW CREEK GAZETTE", 44, ink, HORIZONTAL_ALIGNMENT_CENTER))
	news_box.add_child(_lbl("MORNING EDITION  ·  DAY %d  ·  25¢" % night, 14, ink.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER))
	news_box.add_child(HSeparator.new())
	news_box.add_child(_lbl(spared[0]["news"][0].to_upper(), 30, ink))
	news_box.add_child(_lbl(spared[0]["news"][1], 18, ink.lightened(0.15)))
	news_box.add_child(HSeparator.new())
	if spared.size() > 1:
		news_box.add_child(_lbl(spared[1]["news"][0], 22, ink))
		news_box.add_child(_lbl(spared[1]["news"][1], 16, ink.lightened(0.15)))
		news_box.add_child(HSeparator.new())
	news_box.add_child(_lbl("OBITUARIES", 16, ink.lightened(0.3)))
	news_box.add_child(_lbl("%s, %d, %s. Died peacefully in sleep." % [reaped["name"], reaped["age"], reaped["occ"]], 17, ink))
	news_box.add_child(_lbl("Off the record: " + reaped["obit"], 17, Color(0.45, 0.05, 0.05)))
	news_box.add_child(HSeparator.new())
	news_box.add_child(_lbl("TOWN DARKNESS   +%d%%" % int(round(delta)), 18, Color(0.5, 0.05, 0.05)))
	var bar := _make_dark_bar(); bar.custom_minimum_size = Vector2(780, 22); bar.value = before
	news_box.add_child(bar)
	var cont := _btn("  CONTINUE  ", _after_news)
	var cc := CenterContainer.new(); cc.add_child(cont); news_box.add_child(cc)

	news_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state = S.NEWS
	await _fade_to(0.0, 0.6)
	play("paper")
	await get_tree().create_timer(0.8).timeout
	play("dread", -6 if delta < 20 else 0)
	var tw := create_tween(); tw.tween_property(bar, "value", darkness, 1.5)
	dark_bar.value = darkness
	_update_town()
	_focus_later(cont)

func _after_news() -> void:
	if state != S.NEWS: return
	state = S.BUSY
	await _fade_to(1.0, 0.6)
	news_panel.visible = false
	if darkness >= 100.0 or night >= MAX_NIGHTS:
		_show_end()
		await _fade_to(0.0, 0.8)
	else:
		_start_night()

func _show_end() -> void:
	state = S.END
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear(end_box)
	var fallen := darkness >= 100.0
	var good := 0
	for h in history:
		if h["reaped"]["harm"] >= h["best"]: good += 1
	var rating := ""
	if fallen: rating = "TERMINATED. Hollow Creek has fallen into darkness."
	elif good == history.size(): rating = "EMPLOYEE OF THE MONTH. Marge is buying you a coffee."
	elif darkness < 50: rating = "MEETS EXPECTATIONS. The lights are still on... mostly."
	else: rating = "NEEDS IMPROVEMENT. Corporate has scheduled a 'quick chat'."
	end_box.add_child(_lbl("REAPER HR — PERFORMANCE REVIEW", 40, Color(0.85, 0.1, 0.1), HORIZONTAL_ALIGNMENT_CENTER))
	end_box.add_child(HSeparator.new())
	end_box.add_child(_lbl("Nights survived: %d     Final town darkness: %d%%" % [history.size(), int(darkness)], 22, Color(0.9, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	end_box.add_child(_lbl("Best possible call made: %d of %d nights" % [good, history.size()], 22, Color(0.9, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	for h in history:
		var r: Dictionary = h["reaped"]
		var mark := "✓ best call" if r["harm"] >= h["best"] else "✗ someone worse walked free"
		end_box.add_child(_lbl("Night %d: reaped %s (%s) — %s" % [h["night"], r["name"], r["label"].capitalize(), mark], 18, Color(0.7, 0.65, 0.6), HORIZONTAL_ALIGNMENT_CENTER))
	end_box.add_child(_lbl(" ", 8))
	end_box.add_child(_lbl(rating, 26, Color(1, 0.8, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
	end_box.add_child(_lbl("Thanks for playing the Reaper HR demo. More shifts coming soon.", 16, Color(0.5, 0.5, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
	var again := _btn("  CLOCK IN AGAIN  ", _start_game)
	var cc := CenterContainer.new(); cc.add_child(again); end_box.add_child(cc)
	end_panel.visible = true
	_focus_later(again)

func _pause() -> void:
	state = S.PAUSE
	pause_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_focus_later(pause_panel.find_child("Resume", true, false))

func _resume() -> void:
	pause_panel.visible = false
	state = S.LOOK
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------------------------------------------------------------- loop

func _unhandled_input(event: InputEvent) -> void:
	match state:
		S.LOOK:
			if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				yaw -= event.relative.x * 0.12
				pitch -= event.relative.y * 0.12
			elif event.is_action_pressed("pause"):
				_pause()
			elif event.is_action_pressed("interact"):
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				elif hover_id != "":
					_interact(hover_id)
		S.DIALOG:
			if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
				_advance_dialog()
		S.COMPUTER:
			if event.is_action_pressed("pause") or event.is_action_pressed("back"):
				_close_computer()
		S.CONFIRM:
			if event.is_action_pressed("pause") or event.is_action_pressed("back"):
				_cancel_confirm()
		S.PAUSE:
			if event.is_action_pressed("pause") or event.is_action_pressed("back"):
				_resume()

func _process(delta: float) -> void:
	# controller look
	if state == S.LOOK:
		var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		var lv := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if lv.length() > v.length(): v = lv
		if v.length() > 0.18:
			yaw -= v.x * 140.0 * delta
			pitch -= v.y * 100.0 * delta
	yaw = clamp(yaw, -105.0, 105.0)
	pitch = clamp(pitch, -55.0, 45.0)
	cam.rotation_degrees = Vector3(pitch, yaw, 0)

	# phone shake
	if phone_ringing:
		phone_handset.position.y = 0.11 + abs(sin(Time.get_ticks_msec() * 0.05)) * 0.015
		phone_handset.rotation_degrees.z = sin(Time.get_ticks_msec() * 0.07) * 4.0
	else:
		phone_handset.position.y = 0.11
		phone_handset.rotation_degrees.z = 0

	# typewriter
	if state == S.DIALOG and dialog_text.visible_characters != -1:
		type_t += delta * 45.0
		var n := int(type_t)
		if n != dialog_text.visible_characters:
			if n % 3 == 0: play("tick", -18)
			dialog_text.visible_characters = n
			if n >= dialog_text.text.length(): dialog_text.visible_characters = -1

	# lamp flicker & clock
	if lamp_on:
		lamp_light.light_energy = 1.1 if rng.randf() > 0.004 else 0.2
	var t := Time.get_ticks_msec() / 1000.0
	clock_min_hand.rotation_degrees.z = -(282.0 + t * 0.6)
	clock_hr_hand.rotation_degrees.z = -(345.0 + t * 0.05)
	crosshair.visible = state == S.LOOK

func _physics_process(_d: float) -> void:
	hover_id = ""
	if state != S.LOOK:
		return
	var from := cam.global_position
	var to := from + -cam.global_transform.basis.z * 4.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("id"):
		hover_id = hit.collider.get_meta("id")
	prompt.text = _prompt_for(hover_id)

func _prompt_for(id: String) -> String:
	match id:
		"phone": return "[E / A]  Answer phone" if phone_ringing else "[E / A]  Phone"
		"computer": return "[E / A]  Open case files" if files_ready else "[E / A]  Computer"
		"lamp": return "[E / A]  Lamp"
		"window": return "[E / A]  Look outside"
		"": return ""
		_: return "[E / A]  Inspect"
