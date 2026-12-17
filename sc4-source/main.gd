# SPDX-License-Identifier: AGPL-3.0-or-later
extends Node3D
const District := preload("res://district.gd")
const RegionCamera := preload("res://region_camera.gd")
const DistrictTerrain := preload("res://district_terrain.gd")
const START_FOCUS := Vector3(31, 0, 65)
const RIVER_WIDTH := 120
const RIVER_HEIGHT := 100
var world := District.new()
var viewer := RegionCamera.new()
var construction := Node3D.new()
var canvas := CanvasLayer.new()
var ui := Control.new()
var region_mode := true
var last_point := Vector2.ZERO
var dragging := false
var travel := 0.0
var choice := "road"
var headline: Label
var status_line: Label
var cash_line: Label
var tool_box: HBoxContainer
var region_card: PanelContainer
var play_controls: HBoxContainer
var location: Label
var tool_buttons := {}
var mesh_cache := {}
var building_index := {}
var running := false
var clock := 0.0

func _ready() -> void:
	add_child(DirectionalLight3D.new())
	var sun: DirectionalLight3D = get_child(0)
	sun.rotation_degrees = Vector3(-58, -24, 0)
	sun.light_energy = 1.26
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e1f4eb")
	env.environment.ambient_light_energy = .8
	add_child(env)
	var base := DistrictTerrain.new()
	base.build(world)
	add_child(base)
	add_child(construction)
	add_child(viewer)
	viewer.current = true
	_add_vegetation()
	add_child(canvas)
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_show_region()

func _layout() -> void:
	var width := get_viewport().get_visible_rect().size.x
	var narrow := width < 850.0
	if region_card:
		region_card.offset_left = -minf(212, width*.5-12)
		region_card.offset_right = minf(212, width*.5-12)
	if cash_line:
		cash_line.add_theme_font_size_override("font_size", 15 if narrow else 18)
	if headline:
		headline.add_theme_font_size_override("font_size", 30 if narrow else 36)
	viewer.narrow = 1.32 if narrow and region_mode else 1.0
	viewer.view()

func _style(bg: Color, edge: Color, radius: int=12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _text(label: String, size: int, color: Color=Color("#f0f5e7")) -> Label:
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	return l

func _button(title: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size.y = 44
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal",_style(Color("#173a33"),Color("#40685b"),8))
	b.add_theme_stylebox_override("hover",_style(Color("#275749"),Color("#88a793"),8))
	b.add_theme_stylebox_override("pressed",_style(Color("#abc982"),Color("#bed89a"),8))
	b.add_theme_color_override("font_pressed_color",Color("#123026"))
	b.add_theme_font_size_override("font_size",17)
	b.pressed.connect(fn)
	return b

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",_style(Color("#102923ec"),Color("#476858"),12))
	return p

func _ui() -> void:
	var top := _panel()
	ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_right = -12
	top.offset_top = 12
	top.offset_bottom = 88
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",16)
	top.add_child(header)
	var identity := VBoxContainer.new()
	header.add_child(identity)
	headline = _text("OpenCity",36)
	identity.add_child(headline)
	location = _text("COMMEWIJNE  /  REGION 01",15,Color("#b7d5a6"))
	identity.add_child(location)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	cash_line = _text("",18)
	cash_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cash_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(cash_line)
	var side := VBoxContainer.new()
	ui.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	side.offset_right = -12
	side.offset_left = -95
	side.offset_top = -100
	side.add_child(_button("+",func():viewer.zoom_step(1)))
	side.add_child(_button("−",func():viewer.zoom_step(-1)))
	side.add_child(_button("Rotate",func():viewer.rotate_step()))
	region_card = _panel()
	ui.add_child(region_card)
	region_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	region_card.offset_left = -212
	region_card.offset_right = 212
	region_card.offset_top = -176
	region_card.offset_bottom = -38
	var desc := VBoxContainer.new()
	region_card.add_child(desc)
	desc.add_child(_text("Mariënbosch",31))
	desc.add_child(_text("RIVERFRONT DISTRICT  /  01",14,Color("#b7d5a6")))
	desc.add_child(_button("Start a town",_new_district))
	desc.add_child(_button("Resume saved town",_resume_district))
	var controls := _panel()
	ui.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 12
	controls.offset_right = -12
	controls.offset_top = -160
	controls.offset_bottom = -31
	var bottom := VBoxContainer.new()
	controls.add_child(bottom)
	status_line = _text("",18,Color("#d8eac4"))
	status_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bottom.add_child(status_line)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 47
	bottom.add_child(scroll)
	tool_box = HBoxContainer.new()
	scroll.add_child(tool_box)
	for x in [["road","Road"],["homes","Homes"],["shops","Shops"],["ferry","Ferry"],["power","Power"],["park","Park"],["inspect","Inspect"]]:
		var kind: String = x[0]
		var label: String = x[1]
		var tool_button := _button(label + (" • "+str(world.PRICES[kind]) if world.PRICES.has(kind) else ""),_select.bind(kind))
		tool_button.toggle_mode = true
		tool_box.add_child(tool_button)
		tool_buttons[kind] = tool_button
	play_controls = HBoxContainer.new()
	bottom.add_child(play_controls)
	play_controls.add_child(_button("Next month",_advance))
	play_controls.add_child(_button("Save town",_save))
	play_controls.add_child(_button("Region",_show_region))
	controls.name = "ConstructionHUD"
	var footer := _text("© OpenStreetMap contributors   ·   Approximate game map, not a survey",13,Color("#dbf0d5"))
	ui.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -29
	footer.offset_bottom = -5
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _hud() -> void:
	if region_mode:
		cash_line.text = "SURINAME\n5.87655° N"
	else:
		cash_line.text = "%s cr   ·   Month %d\n%d residents   ·   %d jobs" % [str(world.cash),world.month,world.arrived,world.workers]

func _show_region() -> void:
	region_mode = true
	region_card.show()
	ui.get_node("ConstructionHUD").hide()
	location.text = "COMMEWIJNE  /  REGION 01"
	viewer.focus = Vector3(54,0,51)
	viewer.zoom = 2 if get_viewport().get_visible_rect().size.x > 600 else 1
	_layout()
	_hud()

func _enter() -> void:
	region_mode = false
	region_card.hide()
	ui.get_node("ConstructionHUD").show()
	location.text = "MARIËNBOSCH  /  DISTRICT 01"
	viewer.focus = START_FOCUS
	viewer.zoom = 3
	_layout()
	_sync_models()
	_select("road")
	status_line.text = "Place a ferry on the bank, then connect roads, power and zones."
	_hud()

func _new_district() -> void:
	world = District.new()
	_enter()

func _resume_district() -> void:
	if world.resume():
		_enter()
	else:
		region_card.get_child(0).get_child(3).text = "No local save found"

func _select(kind: String) -> void:
	choice = kind
	for k in tool_buttons:
		tool_buttons[k].set_pressed_no_signal(k == choice)
	status_line.text = "Tap the map to " + ("inspect a lot." if kind == "inspect" else "place "+kind+".")

func _save() -> void:
	status_line.text = "Town saved on this device." if world.save() else "This browser did not allow the town to be saved."

func _advance() -> void:
	world.advance()
	_sync_models()
	_hud()
	status_line.text = "Monthly balance: %s%d credits. %d residents and %d jobs." % ["+" if world.net>=0 else "", world.net,world.arrived,world.workers]

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			viewer.zoom_step(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				dragging = true
				travel = 0
				last_point = e.position
			else:
				if dragging and travel < 12 and not region_mode:
					_build(viewer.plane_tile(e.position))
				dragging = false
	elif e is InputEventMouseMotion and dragging:
		if not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			dragging = false
			return
		var delta: Vector2 = e.position-last_point
		travel += delta.length()
		if travel >= 12:
			viewer.pan_pixels(delta)
		last_point = e.position
	elif e is InputEventMagnifyGesture:
		if e.factor > 1.18:
			viewer.zoom_step(1)
		elif e.factor < .84:
			viewer.zoom_step(-1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_PLUS, KEY_EQUAL: viewer.zoom_step(1)
			KEY_MINUS: viewer.zoom_step(-1)
			KEY_R: viewer.rotate_step()

func _build(at: Vector2i) -> void:
	if choice == "inspect":
		status_line.text = world.status(at)
		return
	var err := world.build(choice,at)
	status_line.text = err if not err.is_empty() else "%s placed. %s" % [choice.capitalize(),world.status(at)]
	_sync_models()
	_hud()

func _box(parent: Node3D, p: Vector3, dims: Vector3, color: Color) -> void:
	var key := str(dims)+color.to_html()
	if not mesh_cache.has(key):
		var box := BoxMesh.new()
		box.size = dims
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = .87
		box.material = material
		mesh_cache[key] = box
	var n := MeshInstance3D.new()
	n.mesh = mesh_cache[key]
	n.position = p
	parent.add_child(n)

func _add_vegetation() -> void:
	var transforms: Array[Transform3D] = []
	for z in range(RIVER_HEIGHT):
		for x in range(RIVER_WIDTH):
			var r := posmod(x*67+z*173+x*z,199)
			var d := world.terrain(Vector2i(x,z))
			if (d == "T" and r < 120) or (d == "." and r < 5):
				var h := .7+float(r%9)/35.0
				transforms.append(Transform3D(Basis.from_scale(Vector3(.38,h,.38)),Vector3(x+.48,h*.59,z+.48)))
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	var crown := SphereMesh.new()
	crown.radial_segments = 8
	crown.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#315947")
	crown.material = mat
	m.mesh = crown
	m.instance_count = transforms.size()
	for i in range(transforms.size()):
		m.set_instance_transform(i,transforms[i])
	var grove := MultiMeshInstance3D.new()
	grove.multimesh = m
	add_child(grove)

func _sync_models() -> void:
	for p in building_index.keys():
		if not world.placed.has(p):
			building_index[p].node.queue_free()
			building_index.erase(p)
	for p in world.placed:
		var a: Dictionary = world.placed[p]
		var stage := int(a.people > 0) + int(a.people >= 7)
		if building_index.has(p):
			if building_index[p].stage == stage:
				continue
			building_index[p].node.queue_free()
		var plot := Node3D.new()
		plot.position = Vector3(p.x+.5,0,p.y+.5)
		construction.add_child(plot)
		building_index[p] = {"node":plot,"stage":stage}
		match a.kind:
			"road":
				_box(plot,Vector3(0,.035,0),Vector3(.88,.07,.88),Color("#555d51"))
				_box(plot,Vector3(0,.074,0),Vector3(.35,.01,.03),Color("#d7c991"))
			"ferry":
				_box(plot,Vector3(0,.12,0),Vector3(.9,.24,.9),Color("#b09168"))
				_box(plot,Vector3(0,.48,.12),Vector3(.68,.48,.45),Color("#dfc396"))
				_box(plot,Vector3(0,.76,.12),Vector3(.76,.12,.53),Color("#5f8270"))
			"power":
				_box(plot,Vector3(0,.28,0),Vector3(.83,.56,.83),Color("#b49c73"))
				_box(plot,Vector3(.18,.84,.14),Vector3(.14,.8,.15),Color("#8d6755"))
			"park":
				_box(plot,Vector3(0,.07,0),Vector3(.83,.14,.83),Color("#aec278"))
				_box(plot,Vector3(.23,.29,.22),Vector3(.26,.52,.24),Color("#4b784b"))
			"homes","shops":
				var color := Color("#d0a179") if a.kind=="homes" else Color("#97bdad")
				_box(plot,Vector3(0,.045,0),Vector3(.86,.09,.86),color.darkened(.21))
				if stage > 0:
					var h := .34+float(stage)*.33
					_box(plot,Vector3(0,h*.5+.1,0),Vector3(.57,h,.57),color)
					_box(plot,Vector3(0,h+.14,0),Vector3(.71,.14,.68),Color("#a35948") if a.kind=="homes" else Color("#487067"))
					_box(plot,Vector3(0,.24,.292),Vector3(.14,.27,.016),Color("#4e5e52"))
