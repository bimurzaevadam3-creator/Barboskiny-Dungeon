extends Node3D

# First playable prototype based on the supplied cartoon gameplay footage.
# The player remains in a first-person corridor while creatures approach.
# The two observed special actions are represented by a magic wand and a water bucket.

var score := 0
var coins := 0
var lives := 3
var enemies: Array[Node3D] = []
var spawn_clock := 0.0
var action_cooldown := 0.0
var water_cooldown := 0.0
var hud: Label
var score_label: Label
var life_label: Label
var message_label: Label
var camera: Camera3D
var wand_button: Button
var water_button: Button
var attack_button: Button
var corridor_material: StandardMaterial3D

func _ready() -> void:
	_build_world()
	_build_hud()
	_spawn_enemy()
	_spawn_enemy()

func _process(delta: float) -> void:
	spawn_clock += delta
	action_cooldown = maxf(0.0, action_cooldown - delta)
	water_cooldown = maxf(0.0, water_cooldown - delta)
	if spawn_clock > 4.2 and enemies.size() < 4:
		spawn_clock = 0.0
		_spawn_enemy()
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy):
			enemies.erase(enemy)
			continue
		enemy.position.z += delta * float(enemy.get_meta("speed", 2.0))
		enemy.rotate_y(delta * 0.45)
		if enemy.position.z > 1.0:
			enemies.erase(enemy)
			enemy.queue_free()
			lives -= 1
			_update_hud()
			if lives <= 0:
				message_label.text = "ИГРА ОКОНЧЕНА — нажми «Заново»"
				_set_actions_enabled(false)
	if Input.is_action_just_pressed("ui_accept"):
		_magic_action()

func _build_world() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.65, 2.6)
	camera.rotation = Vector3.ZERO
	camera.current = true
	add_child(camera)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.37, 0.23)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)
	_make_corridor()
	_build_first_person_items()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -25, 0)
	light.light_energy = 0.55
	add_child(light)
	for z in [-9.0, -18.0, -27.0]:
		_add_torch(Vector3(-2.85, 2.35, z))
		_add_torch(Vector3(2.85, 2.35, z - 4.0))

func _make_mat(color: Color, rough := 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _make_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _make_corridor() -> void:
	corridor_material = _make_mat(Color(0.43, 0.25, 0.105))
	var floor_mat := _make_mat(Color(0.30, 0.20, 0.12))
	var ceiling_mat := _make_mat(Color(0.39, 0.31, 0.22))
	_make_box(self, Vector3(6, 0.25, 48), Vector3(0, -0.15, -20), floor_mat)
	_make_box(self, Vector3(6, 0.25, 48), Vector3(0, 3.35, -20), ceiling_mat)
	_make_box(self, Vector3(0.25, 3.5, 48), Vector3(-3, 1.6, -20), corridor_material)
	_make_box(self, Vector3(0.25, 3.5, 48), Vector3(3, 1.6, -20), corridor_material)
	# Repeating raised seams give the walls a chunky brick-like rhythm.
	var seam_mat := _make_mat(Color(0.61, 0.39, 0.19))
	for z in range(-43, 2, 2):
		for y in [0.55, 1.25, 1.95, 2.65]:
			_make_box(self, Vector3(0.035, 0.045, 5.85), Vector3(-2.86, y, float(z)), seam_mat)
			_make_box(self, Vector3(0.035, 0.045, 5.85), Vector3(2.86, y, float(z)), seam_mat)
	_add_end_wall()

func _add_end_wall() -> void:
	_make_box(self, Vector3(6, 3.5, 0.25), Vector3(0, 1.6, -44), corridor_material)

func _add_torch(pos: Vector3) -> void:
	var holder := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = 0.16
	mesh.height = 0.35
	holder.mesh = mesh
	holder.position = pos
	holder.material_override = _make_mat(Color(0.20, 0.11, 0.06))
	add_child(holder)
	var flame := OmniLight3D.new()
	flame.position = pos + Vector3(0, 0.38, 0)
	flame.light_color = Color(1.0, 0.48, 0.12)
	flame.light_energy = 2.2
	flame.omni_range = 7.0
	add_child(flame)
	var glow := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.3
	glow.mesh = sphere
	glow.position = flame.position
	glow.material_override = _make_mat(Color(1.0, 0.55, 0.08), 0.3)
	add_child(glow)


func _build_first_person_items() -> void:
	# Simple visible first-person props; replace with authored models when available.
	var wand := Node3D.new()
	wand.name = "MagicWandView"
	wand.position = Vector3(0.72, -0.48, -1.05)
	camera.add_child(wand)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.035
	stick.bottom_radius = 0.045
	stick.height = 0.78
	var stick_mesh := MeshInstance3D.new()
	stick_mesh.mesh = stick
	stick_mesh.rotation_degrees.z = -24
	stick_mesh.material_override = _make_mat(Color(0.34, 0.16, 0.07))
	wand.add_child(stick_mesh)
	var tip := SphereMesh.new()
	tip.radius = 0.10
	tip.height = 0.20
	var tip_mesh := MeshInstance3D.new()
	tip_mesh.mesh = tip
	tip_mesh.position = Vector3(-0.15, 0.34, 0)
	tip_mesh.material_override = _make_mat(Color(0.55, 0.85, 1.0), 0.25)
	wand.add_child(tip_mesh)
	var bucket := Node3D.new()
	bucket.name = "WaterBucketView"
	bucket.position = Vector3(-0.72, -0.56, -1.0)
	camera.add_child(bucket)
	var bucket_mesh := CylinderMesh.new()
	bucket_mesh.top_radius = 0.25
	bucket_mesh.bottom_radius = 0.18
	bucket_mesh.height = 0.38
	var bucket_body := MeshInstance3D.new()
	bucket_body.mesh = bucket_mesh
	bucket_body.material_override = _make_mat(Color(0.48, 0.28, 0.12))
	bucket.add_child(bucket_body)
	var water := CylinderMesh.new()
	water.top_radius = 0.20
	water.bottom_radius = 0.20
	water.height = 0.025
	var water_top := MeshInstance3D.new()
	water_top.mesh = water
	water_top.position.y = 0.17
	water_top.material_override = _make_mat(Color(0.10, 0.55, 0.95), 0.2)
	bucket.add_child(water_top)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.08, 0.055, 0.035, 0.82)
	panel.position = Vector2(0, 0)
	panel.size = Vector2(1280, 78)
	layer.add_child(panel)
	score_label = Label.new()
	score_label.position = Vector2(28, 12)
	score_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(score_label)
	life_label = Label.new()
	life_label.position = Vector2(1040, 12)
	life_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(life_label)
	message_label = Label.new()
	message_label.position = Vector2(400, 86)
	message_label.size = Vector2(480, 50)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 24)
	layer.add_child(message_label)
	var bottom := ColorRect.new()
	bottom.color = Color(0.07, 0.045, 0.025, 0.88)
	bottom.position = Vector2(0, 600)
	bottom.size = Vector2(1280, 120)
	layer.add_child(bottom)
	var title := Label.new()
	title.text = "ОРУЖИЕ"
	title.position = Vector2(550, 604)
	title.add_theme_font_size_override("font_size", 18)
	layer.add_child(title)
	wand_button = _make_button(layer, "✨ ВОЛШЕБНАЯ ПАЛОЧКА", Vector2(300, 640), Vector2(270, 58), _magic_action)
	water_button = _make_button(layer, "🪣 ВЕДРО ВОДЫ", Vector2(590, 640), Vector2(250, 58), _water_action)
	attack_button = _make_button(layer, "УДАР", Vector2(860, 640), Vector2(150, 58), _attack_action)
	var restart := _make_button(layer, "ЗАНОВО", Vector2(1040, 640), Vector2(170, 58), _restart)
	_update_hud()

func _make_button(parent: Node, caption: String, pos: Vector2, size: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _spawn_enemy() -> void:
	var enemy := Node3D.new()
	enemy.position = Vector3(randf_range(-1.25, 1.25), 0.0, -20.0)
	enemy.set_meta("speed", randf_range(1.25, 2.2))
	var kind := randi_range(0, 2)
	if kind == 0:
		_build_cat(enemy)
	elif kind == 1:
		_build_troll(enemy)
	else:
		_build_goblin(enemy)
	add_child(enemy)
	enemies.append(enemy)

func _part(parent: Node3D, shape: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = shape
	p.position = pos
	p.material_override = _make_mat(color, 0.72)
	parent.add_child(p)
	return p

func _build_cat(root: Node3D) -> void:
	var dark := Color(0.035, 0.045, 0.075)
	var body := SphereMesh.new()
	body.radius = 0.65
	body.height = 1.3
	_part(root, body, Vector3(0, 1.0, 0), dark)
	var head := SphereMesh.new()
	head.radius = 0.52
	head.height = 1.04
	_part(root, head, Vector3(0, 1.85, 0.02), Color(0.035, 0.045, 0.075))
	for x in [-0.28, 0.28]:
		var eye := SphereMesh.new()
		eye.radius = 0.105
		eye.height = 0.21
		_part(root, eye, Vector3(x, 1.95, -0.43), Color(1.0, 0.82, 0.18))
	var nose := SphereMesh.new()
	nose.radius = 0.10
	nose.height = 0.12
	_part(root, nose, Vector3(0, 1.68, -0.51), Color(0.8, 0.2, 0.28))
	var tail := CylinderMesh.new()
	tail.top_radius = 0.07
	tail.bottom_radius = 0.07
	tail.height = 1.25
	var t := _part(root, tail, Vector3(0.72, 1.1, 0.15), dark)
	t.rotation_degrees.z = -55
	enemy_name(root, "ШАМАНКА")

func _build_troll(root: Node3D) -> void:
	var body := CapsuleMesh.new()
	body.radius = 0.52
	body.height = 1.8
	_part(root, body, Vector3(0, 1.15, 0), Color(0.24, 0.42, 0.34))
	var head := SphereMesh.new()
	head.radius = 0.43
	head.height = 0.86
	_part(root, head, Vector3(0, 2.15, 0), Color(0.50, 0.30, 0.20))
	var club := CylinderMesh.new()
	club.top_radius = 0.25
	club.bottom_radius = 0.13
	club.height = 1.5
	var c := _part(root, club, Vector3(0.72, 2.1, 0), Color(0.20, 0.10, 0.045))
	c.rotation_degrees.z = -25
	enemy_name(root, "ЛЕШИЙ ОСТРОЗУБ")

func _build_goblin(root: Node3D) -> void:
	var body := SphereMesh.new()
	body.radius = 0.65
	body.height = 1.3
	_part(root, body, Vector3(0, 1.0, 0), Color(0.12, 0.36, 0.43))
	var head := SphereMesh.new()
	head.radius = 0.58
	head.height = 1.16
	_part(root, head, Vector3(0, 1.9, 0), Color(0.28, 0.52, 0.56))
	for x in [-0.27, 0.27]:
		var tooth := BoxMesh.new()
		tooth.size = Vector3(0.13, 0.32, 0.13)
		_part(root, tooth, Vector3(x, 1.55, -0.47), Color(0.95, 0.9, 0.72))
	var shield := CylinderMesh.new()
	shield.top_radius = 0.42
	shield.bottom_radius = 0.42
	shield.height = 0.12
	var s := _part(root, shield, Vector3(-0.75, 1.0, -0.15), Color(0.45, 0.42, 0.35))
	s.rotation_degrees.z = 90
	enemy_name(root, "ТРОЛЛЬ")

func enemy_name(root: Node3D, label: String) -> void:
	root.set_meta("name", label)

func _magic_action() -> void:
	if action_cooldown > 0.0 or lives <= 0:
		return
	action_cooldown = 1.15
	message_label.text = "ВОЛШЕБНАЯ ПАЛОЧКА!"
	var target := _nearest_enemy()
	_cast_magic_bolt(target)

func _cast_magic_bolt(target: Node3D) -> void:
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.36
	orb.mesh = sphere
	orb.material_override = _make_mat(Color(0.48, 0.82, 1.0), 0.2)
	orb.position = camera.global_position + camera.global_transform.basis * Vector3(0.55, -0.30, -0.8)
	add_child(orb)
	var destination := camera.global_position + camera.global_transform.basis * Vector3(0, 0, -9)
	if is_instance_valid(target):
		destination = target.global_position + Vector3(0, 1.4, 0)
	var tw := create_tween()
	tw.tween_property(orb, "global_position", destination, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(target):
			_defeat_enemy(target, 15, Color(0.45, 0.8, 1.0))
		_spawn_impact(destination, Color(0.55, 0.85, 1.0))
		orb.queue_free()
	)

func _water_action() -> void:
	if water_cooldown > 0.0 or lives <= 0:
		return
	water_cooldown = 2.8
	message_label.text = "ВЕДРО ВОДЫ!"
	var target := _nearest_enemy()
	_cast_water(target)

func _cast_water(target: Node3D) -> void:
	var origin := camera.global_position + camera.global_transform.basis * Vector3(-0.48, -0.32, -0.75)
	var destination := camera.global_position + camera.global_transform.basis * Vector3(0, -0.1, -7.0)
	if is_instance_valid(target):
		destination = target.global_position + Vector3(0, 1.0, 0)
	var stream := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.11
	mesh.height = origin.distance_to(destination)
	stream.mesh = mesh
	stream.material_override = _make_mat(Color(0.12, 0.58, 1.0, 0.78), 0.18)
	stream.global_position = (origin + destination) * 0.5
	stream.look_at(destination, Vector3.UP)
	stream.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	add_child(stream)
	var splash_at := destination
	var tw := create_tween()
	tw.tween_interval(0.38)
	tw.tween_callback(func():
		if is_instance_valid(target):
			_defeat_enemy(target, 20, Color(0.20, 0.65, 1.0))
		_spawn_impact(splash_at, Color(0.18, 0.62, 1.0))
		stream.queue_free()
	)

func _spawn_impact(at: Vector3, tint: Color) -> void:
	var flash := OmniLight3D.new()
	flash.global_position = at
	flash.light_color = tint
	flash.light_energy = 2.8
	flash.omni_range = 3.8
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.28)
	tw.tween_callback(flash.queue_free)

func _attack_action() -> void:
	if lives <= 0:
		return
	var target := _nearest_enemy()
	if target:
		_defeat_enemy(target, 10, Color(0.95, 0.72, 0.25))
	else:
		message_label.text = "Никого рядом!"

func _nearest_enemy() -> Node3D:
	var nearest: Node3D
	var best := -999.0
	for e in enemies:
		if is_instance_valid(e) and e.position.z > -13.0 and e.position.z > best:
			best = e.position.z
			nearest = e
	return nearest

func _defeat_enemy(enemy: Node3D, points: int, flash_color: Color) -> void:
	if not is_instance_valid(enemy):
		return
	score += points
	coins += 1
	var flash := OmniLight3D.new()
	flash.light_color = flash_color
	flash.light_energy = 3.0
	flash.omni_range = 5.0
	flash.position = enemy.position + Vector3(0, 1.2, 0)
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
	enemies.erase(enemy)
	enemy.queue_free()
	message_label.text = "Попадание! +%d очков" % points
	_update_hud()

func _spawn_spell_flash() -> void:
	var flash := OmniLight3D.new()
	flash.position = Vector3(0, 1.5, -5)
	flash.light_color = Color(0.35, 0.75, 1.0)
	flash.light_energy = 4.0
	flash.omni_range = 6.0
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.35)
	tw.tween_callback(flash.queue_free)

func _update_hud() -> void:
	if is_instance_valid(score_label):
		score_label.text = "ОЧКИ  %03d     МОНЕТЫ  %02d" % [score, coins]
		life_label.text = "ЖИЗНИ  " + "♥ ".repeat(maxi(0, lives))
		if lives <= 0:
			life_label.text = "ЖИЗНИ  0"

func _set_actions_enabled(enabled: bool) -> void:
	wand_button.disabled = not enabled
	water_button.disabled = not enabled
	attack_button.disabled = not enabled

func _restart() -> void:
	score = 0
	coins = 0
	lives = 3
	spawn_clock = 0.0
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	message_label.text = ""
	_set_actions_enabled(true)
	_update_hud()
	_spawn_enemy()
	_spawn_enemy()
