## Suelo con Terrain3D (addon gratuito, MIT): hierba, barro con roderas y charcos en los
## caminos y colinas fuera de la zona jugable. Dentro de 'flat' la altura es 0 para que
## personas, casas y cámara sigan funcionando igual que con el suelo plano.
const TEX := "res://assets/tex/terreno/"
const SIZE := 512

static var current: Node3D


static func available() -> bool:
	return ClassDB.class_exists("Terrain3D") and SFX.settings.get("terreno", true) and not SFX.settings.get("low", false)


static func _asset(name: String, uv: float) -> Resource:
	var t = ClassDB.instantiate("Terrain3DTextureAsset")
	t.name = name
	t.albedo_texture = load(TEX + name + "_alb_ht.png")
	t.normal_texture = load(TEX + name + "_nrm_rgh.png")
	t.uv_scale = uv
	return t


## roads: [[a: Vector2, b: Vector2, radio], ...] (M.roads). mud: [[centro: Vector2, radio], ...].
## lake: [centro: Vector2, radios: Vector2] o [].
static func build(parent: Node, flat: Rect2, roads: Array, mud: Array, lake: Array) -> Node3D:
	var t: Node3D = ClassDB.instantiate("Terrain3D")
	t.name = "Terreno"
	t.free_editor_textures = false
	t.region_size = 256
	parent.add_child(t)
	current = t
	t.material.world_background = 0  # NONE
	t.assets.set_texture_asset(0, _asset("hierba", 0.12))
	t.assets.set_texture_asset(1, _asset("barro", 0.2))
	t.assets.set_texture_asset(2, _asset("roca", 0.08))

	var c := flat.get_center()
	var org := Vector2(c.x - SIZE / 2.0, c.y - SIZE / 2.0)
	var hills := FastNoiseLite.new()
	hills.frequency = 0.008
	var det := FastNoiseLite.new()
	det.frequency = 0.05
	var pud := FastNoiseLite.new()
	pud.frequency = 0.3
	var h := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RF)
	var ctl := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RF)
	var col := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var grass_bits: int = Terrain3DUtil.enc_base(0) | Terrain3DUtil.enc_overlay(1)
	var rock_bits: int = Terrain3DUtil.enc_base(0) | Terrain3DUtil.enc_overlay(2) | Terrain3DUtil.enc_blend(190)
	for px in SIZE:
		for pz in SIZE:
			var w := org + Vector2(px, pz)
			var out := maxf(maxf(flat.position.x - w.x, w.x - flat.end.x), maxf(flat.position.y - w.y, w.y - flat.end.y))
			var k := clampf(out / 45.0, 0.0, 1.0)
			var y := (hills.get_noise_2d(w.x, w.y) * 0.5 + 0.5) * 22.0 * k * k
			var bits := grass_bits
			if k > 0.4 and absf(det.get_noise_2d(w.x * 0.6, w.y * 0.6)) > 0.3:
				bits = rock_bits
			if lake.size() == 2:
				var q: Vector2 = (w - lake[0]) / lake[1]
				y -= clampf(1.0 - q.length(), 0.0, 0.3) * 4.0
			h.set_pixel(px, pz, Color(y, 0, 0, 1))
			ctl.set_pixel(px, pz, Color(Terrain3DUtil.as_float(bits), 0, 0, 1))
			var g := det.get_noise_2d(w.x * 3.0, w.y * 3.0) * 0.5 + 0.5
			col.set_pixel(px, pz, Color(0.55, 0.65, 0.38, 0.5).lerp(Color(0.44, 0.52, 0.27, 0.5), g))

	# Barro: solo se recorre el rectángulo de cada tramo.
	var paint := func(px: int, pz: int, d: float, across: float, ruts: bool) -> void:
		var bl := 255 if d < 0.0 else int(clampf(1.0 - d / 2.2, 0.0, 1.0) * 255.0)
		bl = int(bl * (0.75 + 0.25 * det.get_noise_2d(px * 2.0, pz * 2.0))) if d >= 0.0 else bl
		var old: int = Terrain3DUtil.as_uint(ctl.get_pixel(px, pz).r)
		var oldbl: int = 255 if Terrain3DUtil.get_base(old) == 1 else (Terrain3DUtil.get_blend(old) if Terrain3DUtil.get_overlay(old) == 1 else 0)
		if bl <= oldbl:
			return
		var bits: int = (Terrain3DUtil.enc_base(1) if bl >= 250 else Terrain3DUtil.enc_base(0) | Terrain3DUtil.enc_overlay(1) | Terrain3DUtil.enc_blend(bl))
		ctl.set_pixel(px, pz, Color(Terrain3DUtil.as_float(bits), 0, 0, 1))
		if d >= 0.0:
			return
		var cc := Color(0.74, 0.68, 0.6, 0.45)
		var yy := h.get_pixel(px, pz).r
		if ruts:
			for r in [0.9, -0.9]:
				var rk := clampf(1.0 - absf(across - r) / 0.45, 0.0, 1.0)
				yy -= 0.1 * rk
				cc = cc.lerp(Color(0.48, 0.42, 0.36, 0.12), rk * 0.8)
		if pud.get_noise_2d(px, pz) > 0.55 and d < -0.6:
			cc = Color(0.38, 0.35, 0.33, 0.0)
		h.set_pixel(px, pz, Color(yy, 0, 0, 1))
		col.set_pixel(px, pz, cc)
	for rd in roads:
		var a: Vector2 = rd[0]
		var b: Vector2 = rd[1]
		var r: float = rd[2]
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var lo := (Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * (r + 3.0) - org).floor()
		var hi := (Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * (r + 3.0) - org).ceil()
		for px in range(maxi(0, int(lo.x)), mini(SIZE, int(hi.x))):
			for pz in range(maxi(0, int(lo.y)), mini(SIZE, int(hi.y))):
				var w := org + Vector2(px, pz)
				var cp := Geometry2D.get_closest_point_to_segment(w, a, b)
				paint.call(px, pz, w.distance_to(cp) - r, (w - cp).dot(nrm) if r > 1.6 else 9.0, r > 1.6)
	for m in mud:
		var mc: Vector2 = m[0]
		var mr: float = m[1]
		for px in range(maxi(0, int(mc.x - mr - 3 - org.x)), mini(SIZE, int(mc.x + mr + 3 - org.x))):
			for pz in range(maxi(0, int(mc.y - mr - 3 - org.y)), mini(SIZE, int(mc.y + mr + 3 - org.y))):
				paint.call(px, pz, (org + Vector2(px, pz)).distance_to(mc) - mr, 9.0, false)
	t.data.import_images([h, ctl, col], Vector3(org.x, 0, org.y), 0.0, 1.0)
	return t


## Tono de la hierba según la estación (0 primavera ... 3 invierno).
static func season(s: int) -> void:
	if not is_instance_valid(current):
		return
	var tints := [Color(1, 1, 1), Color(0.95, 0.95, 0.85), Color(1.15, 0.95, 0.65), Color(2.2, 2.2, 2.3)]
	current.assets.get_texture_asset(0).albedo_color = tints[s]
	current.assets.get_texture_asset(1).albedo_color = Color(1, 1, 1) if s < 3 else Color(1.6, 1.6, 1.7)
	_season_plants(s)


## Vegetación con el instanciador de Terrain3D: arbustos y rocas por la aldea (donde 'keep'
## lo permite) y bosque, arbustos y rocas por las colinas. Cada tipo cambia con la estación.
const PLANTS := [
	# [modelo, otoño, invierno, escala mín, escala máx]
	["Bush_1", "Bush_1", "Bush_Snow_1", 1.2, 2.2],
	["Bush_2", "Bush_2", "Bush_Snow_2", 1.2, 2.2],
	["Rock_Moss_3", "Rock_Moss_3", "Rock_Snow_3", 0.9, 1.8],
	["Rock_Moss_6", "Rock_Moss_6", "Rock_Snow_6", 0.9, 1.8],
	["PineTree_2", "PineTree_Autumn_2", "PineTree_Snow_2", 2.4, 3.6],
	["CommonTree_3", "CommonTree_Autumn_3", "CommonTree_Snow_3", 2.4, 3.4],
	["BirchTree_4", "BirchTree_Autumn_4", "BirchTree_Snow_4", 2.4, 3.4],
]


static func scatter(flat: Rect2, keep: Callable) -> void:
	if not is_instance_valid(current):
		return
	var t = current
	for i in PLANTS.size():
		var ma = ClassDB.instantiate("Terrain3DMeshAsset")
		ma.name = PLANTS[i][0]
		ma.scene_file = load("res://assets/nature/%s.glb" % PLANTS[i][0])
		t.assets.set_mesh_asset(i, ma)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var c := flat.get_center()
	var lists := []
	for i in PLANTS.size():
		lists.append([] as Array[Transform3D])
	var low: bool = SFX.settings.get("low", false)
	# Dentro de la aldea: solo arbustos y rocas, donde no estorban.
	for n in (500 if low else 1400):
		var q := Vector2(rng.randf_range(flat.position.x, flat.end.x), rng.randf_range(flat.position.y, flat.end.y))
		if not keep.call(q):
			continue
		var k := rng.randi_range(0, 3)
		_add(lists[k], t, q, rng, PLANTS[k])
	# Colinas: bosque claro con arbustos y rocas.
	for n in (2500 if low else 7000):
		var q := c + Vector2(rng.randf_range(-SIZE / 2.0, SIZE / 2.0), rng.randf_range(-SIZE / 2.0, SIZE / 2.0))
		if flat.grow(6).has_point(q):
			continue
		var k := rng.randi_range(0, PLANTS.size() - 1)
		_add(lists[k], t, q, rng, PLANTS[k])
	for i in PLANTS.size():
		if not lists[i].is_empty():
			t.instancer.add_transforms(i, lists[i])
	_season_plants(int(GS.data["season"]))


static func _add(list: Array, t, q: Vector2, rng: RandomNumberGenerator, plant: Array) -> void:
	var p := Vector3(q.x, 0, q.y)
	p.y = t.data.get_height(p) - 0.05
	if is_nan(p.y):
		return
	var s := rng.randf_range(plant[3], plant[4])
	list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))


static func _season_plants(s: int) -> void:
	for i in PLANTS.size():
		var ma = current.assets.get_mesh_asset(i)
		if ma == null:
			continue
		var nm: String = PLANTS[i][0] if s < 2 else (PLANTS[i][1] if s == 2 else PLANTS[i][2])
		if ma.name != nm:
			ma.name = nm
			ma.scene_file = load("res://assets/nature/%s.glb" % nm)
