extends RefCounted
## Viste al personaje con el campesino de assets/personajes/campesino.glb (modelo sin huesos).
## Cada vértice se pega a los huesos más cercanos del esqueleto animado en la pose de reposo
## ("Idle"), así el campesino camina, corre y se sienta con las mismas animaciones.

const PATH := "res://assets/personajes/campesino.glb"
const HEAD_Z := 1.62  # altura del hueso de la cabeza en el modelo original (z arriba, mira a -y)
const HAND_X := 0.485  # separación lateral de las manos en el modelo original

## Qué huesos puede seguir cada pieza.
const TORSO := ["pelvis", "spine_01", "spine_02", "spine_03"]
const HEAD := ["neck_01", "Head"]
const ARM := ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]
const LEG := ["thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
## Hueso siguiente de cada uno, para tratarlo como segmento.
const NEXT := {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "Head",
	"upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "hand_l": "middle_01_l", "upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "hand_r": "middle_01_r",
	"thigh_l": "calf_l", "calf_l": "foot_l", "foot_l": "ball_l", "ball_l": "ball_leaf_l", "thigh_r": "calf_r", "calf_r": "foot_r", "foot_r": "ball_r", "ball_r": "ball_leaf_r"}

static var _mesh: ArrayMesh
static var _skin: Skin


static func _bones_for(piece: String) -> Array:
	if piece.contains("leg") or piece.contains("boot"):
		return LEG
	if piece.contains("sleeve") or piece.contains("elbow") or piece.contains("forearm") or piece.contains("hand"):
		return ARM
	if piece == "trousers":
		return ["pelvis", "thigh_l", "thigh_r"]
	if piece in ["head", "neck", "hair_back", "beard", "nose", "eye_-0.065", "eye_0.065"] or piece.begins_with("hood"):
		return HEAD
	return TORSO


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Sustituye las mallas del cuerpo por el campesino pegado al esqueleto.
static func dress(actor: Node3D, skel: Skeleton3D, anim: AnimationPlayer) -> void:
	if _mesh == null:
		_build(actor, skel, anim)
	for mi in skel.find_children("*", "MeshInstance3D", true, false):
		mi.visible = false
	var m := MeshInstance3D.new()
	m.mesh = _mesh
	m.skin = _skin
	skel.add_child(m)
	m.skeleton = NodePath("..")


static func _build(actor: Node3D, skel: Skeleton3D, anim: AnimationPlayer) -> void:
	anim.play("Idle")
	anim.seek(0.0, true)
	skel.force_update_all_bone_transforms()
	# Transformación del espacio del esqueleto al del actor (pies en y=0, mira a +z).
	var T := Transform3D()
	var n: Node = skel
	while n != null and n != actor:
		if n is Node3D:
			T = n.transform * T
		n = n.get_parent()
	var pos := {}
	for i in skel.get_bone_count():
		pos[skel.get_bone_name(i)] = T * skel.get_bone_global_pose(i).origin
	var up := Vector3.UP
	var left: Vector3 = (pos["upperarm_l"] - pos["upperarm_r"]).normalized()
	left = (left - up * left.dot(up)).normalized()
	var fwd := left.cross(up)
	var ky: float = pos["Head"].y / HEAD_Z
	var kx: float = absf((pos["hand_l"] - pos["hand_r"]).dot(left)) / 2.0 / HAND_X
	kx = clampf(kx, ky * 0.6, ky)
	var center: Vector3 = pos["pelvis"]
	center.y = 0.0
	var segs := {}
	for b in NEXT:
		var a: Vector3 = pos[b]
		var e: Vector3 = pos.get(NEXT[b], a + up * 0.2)
		if b == "neck_01":
			e = pos["Head"]
		segs[b] = [a, e]
	segs["Head"] = [pos["Head"], pos["Head"] + up * 0.25 * ky]
	var Tinv := T.affine_inverse()

	var src: Node = load(PATH).instantiate()
	var by_mat := {}
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(s)
			var key: String = mat.resource_name if mat else "x"
			if not by_mat.has(key):
				var st := SurfaceTool.new()
				st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				if mat is StandardMaterial3D:
					# El modelo trae los colores en sRGB marcados como lineales: se ven lavados.
					mat = mat.duplicate()
					mat.albedo_color = mat.albedo_color.srgb_to_linear()
					mat.roughness = 0.9
				st.set_material(mat)
				by_mat[key] = st
			var st: SurfaceTool = by_mat[key]
			var arr := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var order: Array = range(verts.size()) if idx == null or idx.is_empty() else Array(idx)
			var cands := _bones_for(String(mi.name))
			for vi in order:
				var p: Vector3 = mi.transform * verts[vi]
				var q: Vector3 = center + left * (p.x * kx) + up * (p.z * ky) + fwd * (-p.y * ky)
				# Dos huesos más cercanos, con peso por distancia.
				var best := ["", 1e9, "", 1e9]
				var side := "_l" if p.x > 0.0 else "_r"
				for b in cands:
					if (b.ends_with("_l") or b.ends_with("_r")) and not b.ends_with(side):
						continue
					var d := _seg_dist(q, segs[b][0], segs[b][1])
					if d < best[1]:
						best = [b, d, best[0], best[1]]
					elif d < best[3]:
						best[2] = b
						best[3] = d
				var w1 := 1.0 / maxf(float(best[1]), 0.01)
				var w2 := 0.0 if best[2] == "" else 1.0 / maxf(float(best[3]), 0.01)
				w2 *= 0.0 if float(best[3]) > float(best[1]) * 2.0 else 1.0
				var tot := w1 + w2
				st.set_bones(PackedInt32Array([skel.find_bone(best[0]), maxi(skel.find_bone(best[2]), 0), 0, 0]))
				st.set_weights(PackedFloat32Array([w1 / tot, w2 / tot, 0, 0]))
				st.add_vertex(Tinv * q)
	src.free()
	_mesh = ArrayMesh.new()
	for key in by_mat:
		var st: SurfaceTool = by_mat[key]
		st.index()
		st.generate_normals()
		st.commit(_mesh)
	_skin = Skin.new()
	for i in skel.get_bone_count():
		_skin.add_named_bind(skel.get_bone_name(i), skel.get_bone_global_pose(i).affine_inverse())
