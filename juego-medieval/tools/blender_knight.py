import bpy, bmesh
from mathutils import Vector

SRC = "/home/user/organizador-app/juego-medieval/assets/ubc/Superhero_Male_FullBody.gltf"
OUT = "/tmp/claude-0/s/236129473723/scratchpad/bl/out/Male_Knight.gltf"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
body = bpy.data.objects["SuperHero_Male"]
arm = bpy.data.objects["Armature"]
for o in list(bpy.data.objects):
	if o.type == 'MESH' and o != body:
		bpy.data.objects.remove(o)
for pb in arm.pose.bones:
	pb.custom_shape = None

def bone_z(name, tail=False):
	b = arm.data.bones[name]
	return (arm.matrix_world @ (b.tail_local if tail else b.head_local)).z

KNEE = bone_z("calf_l")
HIP = bone_z("thigh_l")
HEAD = bone_z("Head")
NECK = bone_z("neck_01")
SHOULDER = bone_z("upperarm_l")
ELBOW = bone_z("lowerarm_l")
TOP = max((body.matrix_world @ v.co).z for v in body.data.vertices)
print("Z", KNEE, HIP, NECK, HEAD, SHOULDER, ELBOW, TOP)

gnames = [g.name for g in body.vertex_groups]

def mat(name, col, metal, rough):
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	p = m.node_tree.nodes["Principled BSDF"]
	p.inputs["Base Color"].default_value = (*col, 1)
	p.inputs["Metallic"].default_value = metal
	p.inputs["Roughness"].default_value = rough
	return m

M_MAIL = mat("Knight_Mail", (0.15, 0.155, 0.165), 0.75, 0.55)
M_PLATE = mat("Knight_Plate", (0.36, 0.37, 0.39), 0.95, 0.35)
M_TABARD = mat("Knight_Tabard", (0.82, 0.8, 0.74), 0.0, 0.9)
M_LEATHER = mat("Knight_Leather", (0.035, 0.016, 0.008), 0.0, 0.75)

def dominant(v):
	best, bw = None, 0.0
	for g in v.groups:
		if g.weight > bw:
			best, bw = gnames[g.group], g.weight
	return best

def piece(name, bones, offset, material, zmin=-9.0, zmax=9.0, keep=None, smooth=0):
	o = body.copy()
	o.data = body.data.copy()
	o.name = name
	bpy.context.collection.objects.link(o)
	me = o.data
	mw = o.matrix_world
	bm = bmesh.new()
	bm.from_mesh(me)
	bm.verts.ensure_lookup_table()
	kill = []
	for v in bm.verts:
		mv = me.vertices[v.index]
		z = (mw @ mv.co).z
		d = dominant(mv)
		ok = d is not None and any(d.startswith(b) for b in bones) and zmin <= z <= zmax
		if ok and keep is not None:
			ok = keep(mw @ mv.co, d)
		if not ok:
			kill.append(v)
	bmesh.ops.delete(bm, geom=kill, context='VERTS')
	# Inflar a lo largo de la normal para que la pieza quede por fuera del cuerpo.
	bm.normal_update()
	for v in bm.verts:
		v.co += v.normal * offset
	for _ in range(smooth):
		bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
	bm.to_mesh(me)
	bm.free()
	me.materials.clear()
	me.materials.append(material)
	for p in me.polygons:
		p.use_smooth = True
	return o

side_l = ("_l",)
pieces = []
# Cota de malla: torso, brazos hasta el codo y muslos hasta medio muslo.
pieces.append(piece("Knight_Mail", ["pelvis", "spine", "clavicle", "upperarm", "lowerarm", "thigh", "calf"], 0.016, M_MAIL,
	zmin=0.1, zmax=NECK + 0.02,
	keep=lambda p, d: not d.startswith("lowerarm") or True))
# Sobreveste: torso y faldón por encima de la rodilla, sin brazos.
pieces.append(piece("Knight_Tabard", ["pelvis", "spine", "thigh"], 0.03, M_TABARD,
	zmin=KNEE + 0.12, zmax=SHOULDER - 0.03, smooth=1))
# Hombreras de placa.
pieces.append(piece("Knight_Pauldrons", ["upperarm", "clavicle"], 0.045, M_PLATE,
	zmin=SHOULDER - 0.13, zmax=SHOULDER + 0.12,
	keep=lambda p, d: abs(p.x) > 0.16, smooth=2))
# Yelmo: parte alta de la cabeza.
pieces.append(piece("Knight_Helmet", ["Head"], 0.028, M_PLATE, zmin=HEAD + 0.105, smooth=2))
# Gorjal de malla en el cuello.
pieces.append(piece("Knight_Coif", ["neck", "Head"], 0.022, M_MAIL, zmin=NECK - 0.02, zmax=HEAD + 0.03,
	keep=lambda p, d: p.y > -0.02 or p.z < HEAD - 0.01))
# Guanteletes.
pieces.append(piece("Knight_Gauntlets", ["hand", "index", "middle", "ring", "pinky", "thumb", "lowerarm"], 0.012, M_LEATHER,
	keep=lambda p, d: not d.startswith("lowerarm") or abs(p.x) > 0.55))
# Grebas y botas.
pieces.append(piece("Knight_Greaves", ["calf", "thigh"], 0.03, M_PLATE, zmin=0.12, zmax=KNEE + 0.1, smooth=1))
pieces.append(piece("Knight_Boots", ["foot", "ball", "calf"], 0.03, M_LEATHER, zmax=0.2, smooth=1))
# Cinturón.
WAIST = HIP + 0.1
pieces.append(piece("Knight_Belt", ["pelvis", "spine_01"], 0.04, M_LEATHER, zmin=WAIST - 0.035, zmax=WAIST + 0.03))

# Nasal del yelmo: barra pegada a la frente, pesada al hueso Head.
bpy.ops.mesh.primitive_cube_add(size=1)
nasal = bpy.context.object
nasal.name = "Knight_Nasal"
head_bone = arm.data.bones["Head"]
front_y = min((body.matrix_world @ v.co).y for v in body.data.vertices if (body.matrix_world @ v.co).z > HEAD + 0.06)
nasal.scale = (0.022, 0.016, 0.085)
nasal.location = (0.0, front_y - 0.022, HEAD + 0.09)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
vg = nasal.vertex_groups.new(name="Head")
vg.add(range(len(nasal.data.vertices)), 1.0, 'REPLACE')
nasal.data.materials.append(M_PLATE)
mod = nasal.modifiers.new("Armature", 'ARMATURE')
mod.object = arm
nasal.parent = arm
pieces.append(nasal)

bpy.data.objects.remove(body)
for o in pieces:
	print("PIECE", o.name, len(o.data.vertices))

import os
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
for o in pieces:
	o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLTF_SEPARATE', use_selection=True,
	export_skins=True, export_animations=False, export_apply=False, export_yup=True)
print("EXPORT OK")
