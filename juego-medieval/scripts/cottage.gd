extends RefCounted
## Casa de labranza de dos plantas hecha a mano: planta baja de piedra encalada, piso de entramado
## volado, tejado de paja con musgo y tablilla, chimenea, escalera exterior al piso, cobertizo y leñera.
## La fachada principal (puerta) mira hacia +z.

const M := preload("res://scripts/models.gd")

static var _moss: StandardMaterial3D
static var _grey: StandardMaterial3D
static var _ivy: StandardMaterial3D
static var _dark: StandardMaterial3D
static var _iron: StandardMaterial3D


static func _mats() -> void:
	M._mats()
	if _moss != null:
		return
	_moss = M._thatch.duplicate()
	_moss.albedo_color = Color(0.5, 0.52, 0.34)
	_grey = M._plank.duplicate()
	_grey.albedo_color = Color(0.72, 0.68, 0.62)
	_ivy = M.flat(Color(0.13, 0.26, 0.09))
	_dark = M.flat(Color(0.06, 0.06, 0.07))
	_iron = M.flat(Color(0.16, 0.16, 0.17))
	_iron.metallic = 0.6


static func _b(n: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := M._bx(n, size, pos, mat)
	m.rotation = rot
	return m


## Viga entre dos puntos del plano de una fachada (x, y) a profundidad z.
static func _beam(n: Node3D, a: Vector2, b: Vector2, z: float, t := 0.16) -> void:
	var d := b - a
	_b(n, Vector3(d.length() + t * 0.5, t, t), Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, z), M._beam, Vector3(0, 0, d.angle()))


## Igual, en una fachada lateral (plano z, y) a x fijo.
static func _beam_side(n: Node3D, a: Vector2, b: Vector2, x: float, t := 0.16) -> void:
	var d := b - a
	_b(n, Vector3(t, t, d.length() + t * 0.5), Vector3(x, (a.y + b.y) / 2, (a.x + b.x) / 2), M._beam, Vector3(-d.angle(), 0, 0))


static func _log(n: Node3D, pos: Vector3, len: float, r: float, rot: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = len
	c.radial_segments = 8
	m.mesh = c
	m.material_override = M._plank
	m.position = pos
	m.rotation = rot
	n.add_child(m)


## Ventana con vidriera emplomada (piso) o reja (planta baja).
static func _window(n: Node3D, x: float, y: float, z: float, w: float, h: float, bars: bool) -> void:
	_b(n, Vector3(w, h, 0.06), Vector3(x, y, z), _dark)
	_b(n, Vector3(w + 0.2, 0.12, 0.14), Vector3(x, y - h / 2 - 0.06, z + 0.03), M._beam)
	_b(n, Vector3(w + 0.2, 0.12, 0.14), Vector3(x, y + h / 2 + 0.06, z + 0.03), M._beam)
	for sd in [-1, 1]:
		_b(n, Vector3(0.1, h, 0.12), Vector3(x + sd * (w / 2 + 0.05), y, z + 0.03), M._beam)
	if bars:
		for k in 4:
			_b(n, Vector3(0.035, h, 0.035), Vector3(x - w / 2 + (k + 0.5) * w / 4, y, z + 0.05), _iron)
		_b(n, Vector3(w, 0.035, 0.035), Vector3(x, y, z + 0.05), _iron)
	else:
		for k in 5:
			var t := -0.45 + k * 0.225
			_b(n, Vector3(0.02, h * 1.35, 0.02), Vector3(x + t * w, y, z + 0.04), _iron, Vector3(0, 0, 0.6))
			_b(n, Vector3(0.02, h * 1.35, 0.02), Vector3(x + t * w, y, z + 0.04), _iron, Vector3(0, 0, -0.6))
		_b(n, Vector3(0.06, h, 0.06), Vector3(x, y, z + 0.05), M._beam)


static func _door(n: Node3D, x: float, y0: float, z: float, w: float, h: float) -> void:
	_b(n, Vector3(w, h, 0.08), Vector3(x, y0 + h / 2, z), _grey)
	for k in [0.25, 0.75]:
		_b(n, Vector3(w * 0.9, 0.05, 0.03), Vector3(x, y0 + h * k, z + 0.05), _iron)
	_b(n, Vector3(w + 0.3, 0.16, 0.18), Vector3(x, y0 + h + 0.08, z + 0.04), M._beam)
	for sd in [-1, 1]:
		_b(n, Vector3(0.14, h, 0.16), Vector3(x + sd * (w / 2 + 0.07), y0 + h / 2, z + 0.04), M._beam)


## Faldón inclinado a lo largo de x: de la cumbrera (zr, ytop) hasta el alero, hacia 'side' (+1 delante).
static func _slope(n: Node3D, x0: float, x1: float, zr: float, ytop: float, run: float, rise: float, side: int, mat: Material, t: float) -> void:
	var ang := atan2(rise, run)
	var L := sqrt(run * run + rise * rise)
	var c := Vector3((x0 + x1) / 2, ytop - rise / 2 + t / 2, zr + side * run / 2)
	_b(n, Vector3(x1 - x0, t, L), c, mat, Vector3(ang * side, 0, 0))


## extras = false: sin cobertizo, leñera ni trastos (cabe en las parcelas estrechas de la calle).
static func build(parent: Node, pos: Vector3, rot: float, s := 1.0, extras := true) -> Node3D:
	_mats()
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	var W := 7.0
	var D := 5.0
	var H1 := 2.7
	var H2 := 2.4
	var J := 0.4  # vuelo del piso sobre la fachada
	var fz := D / 2  # fachada de la planta baja
	var uz := fz + J  # fachada del piso

	# --- Planta baja: piedra con encalado gastado, esquinas de sillar ---
	_b(n, Vector3(W, H1, D), Vector3(0, H1 / 2, 0), M._stonewall)
	_b(n, Vector3(W + 0.15, 0.35, D + 0.15), Vector3(0, 0.17, 0), M._stonewall)
	for p in [[-2.2, 1.55, 3.0, 1.6], [0.9, 1.9, 1.6, 1.3], [-1.0, 0.75, 1.0, 0.8]]:
		_b(n, Vector3(p[2], p[3], 0.04), Vector3(p[0], p[1], fz + 0.02), M._plaster)
	_b(n, Vector3(0.04, 1.4, 3.2), Vector3(-W / 2 - 0.02, 1.6, -0.2), M._plaster)
	for y in [0.35, 1.0, 1.65, 2.3]:
		_b(n, Vector3(0.55, 0.45, 0.45), Vector3(W / 2 - 0.2, y, fz - 0.15), M._stonewall)
		_b(n, Vector3(0.55, 0.45, 0.45), Vector3(-W / 2 + 0.2, y, fz - 0.15), M._stonewall)
	_door(n, -1.2, 0.0, fz + 0.03, 1.0, 2.05)
	_b(n, Vector3(1.4, 0.15, 0.6), Vector3(-1.2, 0.07, fz + 0.35), M._stonewall)
	_window(n, -2.6, 1.45, fz + 0.03, 0.6, 0.7, true)
	# Farol de hierro en su palomilla.
	_b(n, Vector3(0.06, 0.06, 0.45), Vector3(-0.35, 2.25, fz + 0.22), _iron)
	_b(n, Vector3(0.2, 0.3, 0.2), Vector3(-0.35, 2.0, fz + 0.42), _iron)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.35)
	glow.light_energy = 0.0
	glow.omni_range = 5.0
	glow.position = Vector3(-0.35, 2.0, fz + 0.6)
	glow.set_meta("k", "lamp")
	n.add_child(glow)

	# --- Piso de entramado volado ---
	var y2 := H1
	for k in 15:
		_b(n, Vector3(0.14, 0.16, J + 0.3), Vector3(-W / 2 + 0.25 + k * (W - 0.5) / 14.0, y2 - 0.05, fz + J / 2), M._beam)
	_b(n, Vector3(W + 0.1, 0.2, 0.2), Vector3(0, y2 + 0.08, uz - 0.05), M._beam)
	_b(n, Vector3(W, H2, D + J), Vector3(0, y2 + H2 / 2, J / 2), M._plaster)
	var top := y2 + H2
	_b(n, Vector3(W + 0.1, 0.2, 0.2), Vector3(0, top - 0.08, uz + 0.02), M._beam)
	_b(n, Vector3(W + 0.1, 0.16, 0.16), Vector3(0, y2 + 1.05, uz + 0.02), M._beam)
	var zf := uz + 0.04
	for x in [-3.42, -1.75, -0.2, 1.4, 3.42]:
		_beam(n, Vector2(x, y2), Vector2(x, top), zf)
	_beam(n, Vector2(-3.42, y2 + 0.1), Vector2(-2.4, y2 + 1.05), zf)
	_beam(n, Vector2(-1.75, top - 0.1), Vector2(-0.8, y2 + 1.05), zf)
	_beam(n, Vector2(-0.2, y2 + 0.1), Vector2(0.6, y2 + 1.05), zf)
	_beam(n, Vector2(1.4, top - 0.1), Vector2(0.75, y2 + 1.05), zf)
	_window(n, -2.55, y2 + 1.55, uz + 0.03, 0.55, 0.75, false)
	_window(n, 0.6, y2 + 1.55, uz + 0.03, 0.5, 0.7, false)
	_door(n, 2.4, y2 + 0.1, uz + 0.03, 0.85, 1.95)
	# Laterales: postes y una riostra en cada uno.
	for sx in [-1, 1]:
		var x: float = sx * (W / 2 + 0.03)
		for z in [-fz + 0.1, -0.2, uz - 0.1]:
			_beam_side(n, Vector2(z, y2), Vector2(z, top), x)
		_beam_side(n, Vector2(-fz + 0.1, y2 + 1.05), Vector2(uz - 0.1, y2 + 1.05), x)
		_beam_side(n, Vector2(-0.2, y2 + 0.1), Vector2(1.2, top - 0.1), x)

	# --- Tejado a dos aguas (cumbrera a lo largo de x): paja con musgo y un tramo de tablilla ---
	var zr := J / 2
	var half := (D + J) / 2
	var rise := 2.9
	var ov := 0.7
	var run := half + ov
	var rtot := rise * run / half
	var ridge := top + rise
	for side in [-1, 1]:
		_slope(n, -W / 2 - 0.55, 1.3, zr, ridge + 0.25, run, rtot, side, _moss, 0.5)
		_slope(n, 1.3, W / 2 + 0.5, zr, ridge + 0.05, run, rtot, side, M._shingle, 0.16)
	_b(n, Vector3(5.35, 0.45, 0.6), Vector3(-1.375, ridge + 0.3, zr), _moss)
	for sx in [-1, 1]:
		var g := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(D + J, rise, 0.2)
		g.mesh = pm
		g.material_override = M._plaster
		g.position = Vector3(sx * (W / 2 - 0.1), top + rise / 2, zr)
		g.rotation.y = PI / 2
		n.add_child(g)
		var gx: float = sx * (W / 2 + 0.02)
		_beam_side(n, Vector2(zr - half, top), Vector2(zr, ridge), gx)
		_beam_side(n, Vector2(zr + half, top), Vector2(zr, ridge), gx)
		_beam_side(n, Vector2(zr, top), Vector2(zr, ridge - 0.1), gx)
		_beam_side(n, Vector2(zr - half / 2, top + 1.2), Vector2(zr + half / 2, top + 1.2), gx)
	# Canecillos bajo el alero del hastial izquierdo.
	for k in 5:
		_b(n, Vector3(0.6, 0.12, 0.12), Vector3(-W / 2 - 0.25, top + 0.4 + k * 0.5, zr + half - 0.25 - k * 0.45), M._beam)

	# --- Chimenea de piedra ---
	_b(n, Vector3(0.9, ridge - top + 1.8, 0.9), Vector3(2.5, top + (ridge - top + 1.8) / 2 - 0.2, -0.6), M._stonewall)
	_b(n, Vector3(1.1, 0.2, 1.1), Vector3(2.5, ridge + 1.55, -0.6), M._stonewall)
	_b(n, Vector3(0.5, 0.3, 0.5), Vector3(2.5, ridge + 1.8, -0.6), M._stonewall)
	M.chimney_smoke(n, Vector3(2.5, ridge + 2.05, -0.6))

	# --- Rellano y escalera exterior al piso ---
	var lz := uz + 0.55
	_b(n, Vector3(1.9, 0.14, 1.1), Vector3(2.75, y2 + 0.05, lz), _grey)
	for x in [1.85, 3.65]:
		_b(n, Vector3(0.14, y2 + 1.1, 0.14), Vector3(x, (y2 + 1.1) / 2, lz + 0.5), M._beam)
	_b(n, Vector3(1.9, 0.08, 0.1), Vector3(2.75, y2 + 1.0, lz + 0.5), M._beam)
	_b(n, Vector3(0.1, 0.08, 1.1), Vector3(3.65, y2 + 1.0, lz), M._beam)
	for k in 4:
		_b(n, Vector3(0.05, 0.9, 0.05), Vector3(2.0 + k * 0.5, y2 + 0.55, lz + 0.5), M._beam)
	var steps := 12
	var sx0 := -0.4
	var sx1 := 1.8
	var sz := lz + 0.05
	for k in steps:
		var f := (k + 0.5) / steps
		_b(n, Vector3((sx1 - sx0) / steps + 0.05, 0.06, 0.85), Vector3(lerpf(sx0, sx1, f), y2 * (k + 1) / steps, sz), _grey)
	var slen := sqrt(pow(sx1 - sx0, 2) + y2 * y2)
	var sang := atan2(y2, sx1 - sx0)
	for dz in [-0.45, 0.45]:
		_b(n, Vector3(slen, 0.22, 0.07), Vector3((sx0 + sx1) / 2, y2 / 2, sz + dz), _grey, Vector3(0, 0, sang))
	_b(n, Vector3(slen, 0.08, 0.08), Vector3((sx0 + sx1) / 2, y2 / 2 + 0.95, sz + 0.47), M._beam, Vector3(0, 0, sang))
	for k in 4:
		var f := (k + 0.5) / 4.0
		_b(n, Vector3(0.07, 0.95, 0.07), Vector3(lerpf(sx0, sx1, f), y2 * f + 0.48, sz + 0.47), M._beam)

	if extras:
		# --- Cobertizo de tablas a la izquierda ---
		var cx := -W / 2 - 1.0
		_b(n, Vector3(2.0, 2.3, 3.6), Vector3(cx, 1.15, 0.2), _grey)
		_door(n, cx, 0.0, 2.04, 0.9, 1.9)
		_b(n, Vector3(2.6, 0.1, 4.2), Vector3(cx - 0.1, 2.6, 0.2), M._shingle, Vector3(0, 0, 0.3))

		# --- Leñera abierta a la derecha ---
		var lx := W / 2 + 1.1
		_b(n, Vector3(2.2, 2.3, 0.1), Vector3(lx, 1.15, -1.4), _grey)
		_b(n, Vector3(0.1, 2.3, 3.8), Vector3(lx + 1.1, 1.15, 0.45), _grey)
		for z in [-1.3, 2.3]:
			_b(n, Vector3(0.14, 2.4, 0.14), Vector3(lx + 1.05, 1.2, z), M._beam)
		_b(n, Vector3(0.14, 2.4, 0.14), Vector3(lx - 0.2, 1.2, 2.3), M._beam)
		var wr := _b(n, Vector3(2.6, 0.1, 4.2), Vector3(lx, 2.6, 0.45), M._shingle)
		wr.rotation.z = -0.3
		for row in 4:
			for k in 7 - row:
				_log(n, Vector3(lx - 0.1 + row * 0.08, 0.15 + row * 0.27, -0.9 + k * 0.42 + row * 0.2), 1.1, 0.13, Vector3(0, 0, PI / 2))

	# --- Hiedra en la esquina, piedras y barriles ---
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for k in 60:
		var y := r.randf() * 4.4
		var b := _b(n, Vector3(0.12 + r.randf() * 0.18, 0.14 + r.randf() * 0.2, 0.08), Vector3(-W / 2 + 0.15 + r.randf() * (0.35 + y * 0.08), y + 0.1, (fz if y < y2 else uz) + 0.06), _ivy)
		b.rotation.z = r.randf() * 0.8
	if not extras:
		return n
	for k in 10:
		var a := r.randf() * TAU
		_b(n, Vector3(0.22, 0.14, 0.18) * (0.6 + r.randf()), Vector3(r.randf_range(-5, 5), 0.08, fz + 1.2 + r.randf() * 2.0), M._stonewall, Vector3(0, a, 0))
	M.put(n, "village/Barrel.glb", Vector3(W / 2 + 1.5, 0, 2.1), 0.0, 0.9)
	M.put(n, "village/Barrel.glb", Vector3(-W / 2 - 2.3, 0, 1.9), 0.4, 0.9)
	return n
