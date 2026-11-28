extends RefCounted
## Choza de tablas y barro con tejado de paja sujeto con varas y piedras, chimenea de barro,
## corral de varas trenzadas, tocón con hacha, leña partida, carretilla y fogón con caldero.
## La puerta mira hacia +z. extras = false: solo la choza, la leña y el tocón (para las parcelas de la calle).

const M := preload("res://scripts/models.gd")

static var _mud: StandardMaterial3D
static var _straw: StandardMaterial3D
static var _old: StandardMaterial3D
static var _green: StandardMaterial3D
static var _soot: StandardMaterial3D
static var _cut: StandardMaterial3D
static var _rockm: StandardMaterial3D


static func _mats() -> void:
	M._mats()
	if _mud != null:
		return
	_mud = M._plaster.duplicate()
	_mud.albedo_color = Color(0.5, 0.4, 0.3)
	_straw = M._thatch.duplicate()
	_straw.albedo_color = Color(0.68, 0.6, 0.46)
	_old = M._plank.duplicate()
	_old.albedo_color = Color(0.62, 0.56, 0.5)
	_green = M.flat(Color(0.2, 0.25, 0.1))
	_soot = M.flat(Color(0.07, 0.06, 0.06))
	_rockm = M.flat(Color(0.42, 0.4, 0.37))
	_cut = M.flat(Color(0.6, 0.46, 0.3))


static func _b(n: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := M._bx(n, size, pos, mat)
	m.rotation = rot
	return m


static func _cyl(n: Node3D, r: float, h: float, pos: Vector3, rot: Vector3, mat: Material, seg := 8) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	m.mesh = c
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	n.add_child(m)
	return m


static func _rock(n: Node3D, r: float, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.3
	s.radial_segments = 7
	s.rings = 4
	m.mesh = s
	m.material_override = mat
	m.position = pos
	n.add_child(m)


static func build(parent: Node, pos: Vector3, rot: float, s := 1.0, extras := true) -> Node3D:
	_mats()
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var W := 5.0
	var D := 4.0
	var H := 2.4
	var fz := D / 2

	# --- Paredes: barro con troncos apilados abajo y postes de esquina ---
	_b(n, Vector3(W, H, D), Vector3(0, H / 2, 0), _mud)
	for k in 4:
		var y := 0.15 + k * 0.24
		_cyl(n, 0.13, W + 0.2, Vector3(0, y, fz + 0.04), Vector3(0, 0, PI / 2), _old)
		_cyl(n, 0.13, W + 0.2, Vector3(0, y, -fz - 0.04), Vector3(0, 0, PI / 2), _old)
		_cyl(n, 0.13, D + 0.2, Vector3(W / 2 + 0.04, y, 0), Vector3(PI / 2, 0, 0), _old)
		_cyl(n, 0.13, D + 0.2, Vector3(-W / 2 - 0.04, y, 0), Vector3(PI / 2, 0, 0), _old)
	for x in [-W / 2, W / 2]:
		for z in [-fz, fz]:
			_cyl(n, 0.16, H + 0.25, Vector3(x, (H + 0.25) / 2, z), Vector3.ZERO, _old)
	# Tablas verticales gastadas en la mitad derecha de la fachada.
	for k in 7:
		_b(n, Vector3(0.26, H - 1.0, 0.05), Vector3(0.6 + k * 0.27, 1.0 + (H - 1.0) / 2, fz + 0.05), _old, Vector3(0, 0, r.randf_range(-0.03, 0.03)))
	# Puerta de tablas con travesaños en Z.
	var dx := -0.9
	_b(n, Vector3(1.0, 1.75, 0.08), Vector3(dx, 0.88, fz + 0.12), _old)
	for y in [0.35, 1.45]:
		_b(n, Vector3(0.95, 0.1, 0.05), Vector3(dx, y, fz + 0.18), M._beam)
	_b(n, Vector3(1.25, 0.09, 0.05), Vector3(dx, 0.9, fz + 0.18), M._beam, Vector3(0, 0, 0.85))
	for sd in [-1, 1]:
		_cyl(n, 0.08, 1.9, Vector3(dx + sd * 0.58, 0.95, fz + 0.12), Vector3.ZERO, M._beam)
	_b(n, Vector3(1.4, 0.14, 0.18), Vector3(dx, 1.85, fz + 0.12), M._beam)
	# Ventanuco con postigo entreabierto.
	_b(n, Vector3(0.5, 0.42, 0.05), Vector3(1.3, 1.35, fz + 0.1), _soot)
	_b(n, Vector3(0.66, 0.08, 0.1), Vector3(1.3, 1.1, fz + 0.12), M._beam)
	_b(n, Vector3(0.66, 0.08, 0.1), Vector3(1.3, 1.6, fz + 0.12), M._beam)
	_b(n, Vector3(0.3, 0.44, 0.04), Vector3(1.75, 1.35, fz + 0.2), _old, Vector3(0, -0.6, 0))

	# --- Tejado de paja muy caído: hastiales en los lados, cumbrera a lo largo de x ---
	var half := D / 2 + 0.45
	var rise := 2.1
	var ang := atan2(rise, D / 2)
	var L := half / cos(ang)
	var ridge := H + rise
	for sd in [-1, 1]:
		var c := Vector3(0, ridge - half * tan(ang) / 2 + 0.15, sd * half / 2)
		_b(n, Vector3(W + 1.0, 0.45, L), c, _straw, Vector3(ang * sd, 0, 0))
		# Varas atravesadas que sujetan la paja, con piedras encima, y calvas de musgo.
		var bs := Basis(Vector3.RIGHT, ang * sd)
		for k in 6:
			var x := -W / 2 + 0.1 + k * (W - 0.2) / 5.0
			_cyl(n, 0.05, L * 0.95, c + bs * Vector3(x, 0.26, 0), Vector3(ang * sd + PI / 2, 0, 0), M._beam, 5)
			_rock(n, 0.14, c + bs * Vector3(x + 0.08, 0.36, r.randf_range(-0.6, 0.4)), _rockm)
		for k in 3:
			_b(n, Vector3(r.randf_range(0.4, 0.9), 0.05, r.randf_range(0.3, 0.6)), c + bs * Vector3(r.randf_range(-W / 2, W / 2), 0.25, r.randf_range(-L * 0.35, L * 0.35)), _green, Vector3(ang * sd, 0, 0))
	_b(n, Vector3(W + 1.0, 0.35, 0.5), Vector3(0, ridge + 0.25, 0), _straw)
	for sx in [-1, 1]:
		var g := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(D, rise, 0.15)
		g.mesh = pm
		g.material_override = _old
		g.position = Vector3(sx * (W / 2 - 0.05), H + rise / 2, 0)
		g.rotation.y = PI / 2
		n.add_child(g)
	# Varas cruzadas en la cumbrera (horquillas).
	for k in 5:
		var x := -W / 2 + 0.2 + k * (W - 0.4) / 4.0
		_cyl(n, 0.04, 0.9, Vector3(x, ridge + 0.5, 0.15), Vector3(0.7, 0, 0), M._beam, 5)
		_cyl(n, 0.04, 0.9, Vector3(x, ridge + 0.5, -0.15), Vector3(-0.7, 0, 0), M._beam, 5)

	# --- Chimenea de barro en el lado derecho, con humo ---
	_b(n, Vector3(0.8, ridge + 0.6, 0.8), Vector3(W / 2 - 0.4, (ridge + 0.6) / 2, -0.6), _mud)
	_b(n, Vector3(0.95, 0.15, 0.95), Vector3(W / 2 - 0.4, ridge + 0.65, -0.6), _mud)
	var smoke := CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 4.0
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.9
	smoke.gravity = Vector3(0.15, 0.05, 0)
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.0
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	sm.radial_segments = 6
	sm.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.75, 0.75, 0.25)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	smoke.mesh = sm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1.6))
	smoke.scale_amount_curve = curve
	smoke.position = Vector3(W / 2 - 0.4, ridge + 0.8, -0.6)
	n.add_child(smoke)

	if not extras:
		return n
	# --- Corral de varas a la izquierda ---
	var c0 := Vector3(-W / 2 - 5.0, 0, -1.2)
	var c1 := Vector3(-W / 2 - 0.8, 0, 3.4)
	var pts := [c0, Vector3(c1.x, 0, c0.z), c1, Vector3(c0.x + 1.6, 0, c1.z)]
	for i in pts.size():
		M.wattle(n, pts[i], pts[(i + 1) % pts.size()], 1.0)
	M.put(n, "village/Hay.glb", Vector3(c0.x + 1.0, 0, c0.z + 1.0), 0.4, 0.9)

	# --- Delante: tocón con hacha, leña partida, tocones viejos ---
	var st := Vector3(1.0, 0, fz + 2.6)
	_cyl(n, 0.38, 0.6, st + Vector3(0, 0.3, 0), Vector3.ZERO, _old, 10)
	_cyl(n, 0.37, 0.02, st + Vector3(0, 0.61, 0), Vector3.ZERO, _cut, 10)
	_cyl(n, 0.025, 0.8, st + Vector3(0.15, 0.9, 0.05), Vector3(0, 0, -0.5), M._beam, 5)
	_b(n, Vector3(0.22, 0.12, 0.04), st + Vector3(0.0, 0.66, 0.05), M.flat(Color(0.3, 0.3, 0.32)), Vector3(0, 0, -0.5))
	for k in 26:
		var p := st + Vector3(r.randf_range(0.2, 2.2), 0.06 + (k / 9) * 0.12, r.randf_range(-0.6, 0.9))
		_b(n, Vector3(0.36, 0.11, 0.13), p, _cut, Vector3(0, r.randf() * TAU, r.randf_range(-0.2, 0.2)))
	# Pila de leña contra la fachada.
	for row in 3:
		for k in 8 - row * 2:
			_cyl(n, 0.1, 0.55, Vector3(0.3 + k * 0.2 + row * 0.2, 0.1 + row * 0.18, fz + 0.5), Vector3(PI / 2, 0, 0), _cut if (k + row) % 3 == 0 else _old, 6)
	for p in [Vector3(-3.5, 0, fz + 4.5), Vector3(-1.0, 0, fz + 5.5), Vector3(4.5, 0, fz + 3.5)]:
		_cyl(n, 0.32, 0.45, p + Vector3(0, 0.22, 0), Vector3.ZERO, _old, 9)
		_cyl(n, 0.31, 0.02, p + Vector3(0, 0.46, 0), Vector3.ZERO, _cut, 9)

	# --- Carretilla de mano cargada de leña ---
	var cart := Node3D.new()
	cart.position = Vector3(W / 2 + 1.6, 0, fz + 0.8)
	cart.rotation.y = -0.5
	n.add_child(cart)
	_b(cart, Vector3(1.4, 0.06, 0.9), Vector3(0, 0.62, 0), _old)
	for sd in [-1, 1]:
		_b(cart, Vector3(1.4, 0.3, 0.05), Vector3(0, 0.78, sd * 0.45), _old)
		_cyl(cart, 0.4, 0.08, Vector3(0.1, 0.4, sd * 0.55), Vector3(PI / 2, 0, 0), M._beam, 10)
		_b(cart, Vector3(1.4, 0.07, 0.07), Vector3(-1.2, 0.45, sd * 0.35), M._beam, Vector3(0, 0, -0.25))
	for k in 6:
		_cyl(cart, 0.08, 1.2, Vector3(0, 0.75 + (k / 3) * 0.14, -0.25 + (k % 3) * 0.25), Vector3(0, 0, PI / 2), _cut if k % 2 == 0 else _old, 6)

	# --- Fogón detrás a la derecha, con trébede y caldero ---
	var fp := Vector3(W / 2 + 2.0, 0, -fz - 0.5)
	for k in 9:
		var a := k * TAU / 9
		_rock(n, 0.16, fp + Vector3(cos(a) * 0.55, 0.06, sin(a) * 0.55), _rockm)
	for k in 3:
		var a := k * TAU / 3
		_cyl(n, 0.035, 1.5, fp + Vector3(cos(a) * 0.45, 0.68, sin(a) * 0.45), Vector3(-sin(a) * 0.3, 0, cos(a) * 0.3), M._beam, 5)
	_rock(n, 0.3, fp + Vector3(0, 0.55, 0), _soot)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.2)
	fire.light_energy = 0.0
	fire.omni_range = 5.0
	fire.position = fp + Vector3(0, 0.4, 0)
	fire.set_meta("k", "lamp")
	n.add_child(fire)
	return n
