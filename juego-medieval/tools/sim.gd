extends Node
## Simulador de equilibrio: juega solas las mismas batallas y compara con la última vez.
## Uso: tools/equilibrio.sh [guardar]  («guardar»: el resultado pasa a ser la nueva referencia).
## Argumentos internos: parte=I/N juega solo esa parte; informe=N junta las N partes.

const ARMY := preload("res://scripts/army.gd")
const BATTLE := preload("res://tools/sim_batalla.gd")
const BASE := "res://tools/equilibrio_base.json"
const REPORT := "res://tools/equilibrio.md"
const PART := "user://sim_parte_%d.json"
const FOE := {"milicia": 4, "lancero": 6, "arquero": 6, "infante": 8}
const SEEDS := [11, 22, 33, 44, 55]
const GOLD := 240
const MEN := 24
const MIXED := 10
const MAX_TIME := 240.0


## Valores a probar sin tocar army.gd (argumento ajustes={"milicia":{"dmg":9}}).
var tweaks := {}


func _ready() -> void:
	# Sin sonido: los efectos usan el reloj real y harían distinta cada repetición.
	for k in SFX.SOUNDS:
		SFX._last[k] = 1e12
	var res := {}
	var part := 0
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("informe="):
			for i in int(a.trim_prefix("informe=")):
				res.merge(JSON.parse_string(FileAccess.get_file_as_string(PART % i)))
			_report(res)
			get_tree().quit()
			return
		if a.begins_with("ajustes="):
			tweaks = JSON.parse_string(a.trim_prefix("ajustes="))
		if a.begins_with("parte="):
			var p := a.trim_prefix("parte=").split("/")
			part = int(p[0])
			parts = int(p[1])
	var i := -1
	for mode in ["oro", "hombres", "mixto"]:
		for k in ARMY.UNITS:
			i += 1
			if i % parts != part:
				continue
			var cost: int = tweaks.get(k, {}).get("oro", ARMY.UNITS[k]["cost"]["oro"])
			var n: int = {"oro": GOLD / cost, "hombres": MEN, "mixto": MIXED}[mode]
			var row := {"n": n, "wins": 0, "lost": 0.0, "killed": 0.0}
			for s in SEEDS:
				var r: Array = await _fight(k, n, s, MIXED if mode == "mixto" else 0)
				row["wins"] += int(r[0])
				row["lost"] += float(r[1]) / SEEDS.size()
				row["killed"] += float(r[2]) / SEEDS.size()
			res[mode + ":" + k] = row
			print("SIM ", mode, " ", k, " ", row)
	FileAccess.open(PART % part, FileAccess.WRITE).store_string(JSON.stringify(res))
	get_tree().quit()


## Devuelve [victoria, bajas propias, bajas enemigas]. Quien huye cuenta como baja.
func _fight(kind: String, n: int, s: int, infantry: int) -> Array:
	seed(s)
	GS.new_game("Sim", "Ulador", true)
	GS.popups.clear()
	GS.data["player"]["trait"] = "valiente"
	for k in ARMY.UNITS:
		GS.data["army"][k] = 0
	GS.data["army"][kind] = n
	GS.data["army"]["infante"] += infantry
	GS.data["balance"] = tweaks.duplicate(true)
	GS.data["battle"] = {"kind": "campo", "enemy": "simulación", "troops": 2, "army": -1, "wall": 0}
	var b = BATTLE.new()
	b.foe_army = FOE
	b.battle_seed = s
	add_child(b)
	var t := 0.0
	while not b.finished and t < MAX_TIME:
		await get_tree().process_frame
		t += get_process_delta_time()
	var mine: int = b._count(0, false) + b.ally_reserve.size()
	var foes: int = b._count(1) + b.enemy_reserve.size()
	b.queue_free()
	await get_tree().process_frame
	return [foes == 0, n + infantry - mine, b_total() - foes]


func b_total() -> int:
	var t := 0
	for k in FOE:
		t += FOE[k]
	return t


func _report(res: Dictionary) -> void:
	var old = JSON.parse_string(FileAccess.get_file_as_string(BASE)) if FileAccess.file_exists(BASE) else {}
	var out := "# Equilibrio de las tropas\n\nCada tropa lucha contra el mismo ejército enemigo de %d soldados (4 milicia, 6 lanceros, 6 arqueros, 8 hombres de armas), %d veces en terrenos y climas distintos. Sin jugador. Lo genera `tools/sim.gd`.\n" % [b_total(), SEEDS.size()]
	var changes := 0
	for mode in ["oro", "hombres", "mixto"]:
		var title: String = {"oro": "Gastando %d de oro (sin contar hierro, madera ni piel)" % GOLD, "hombres": "Con %d soldados" % MEN, "mixto": "%d soldados junto a %d hombres de armas" % [MIXED, MIXED]}[mode]
		out += "\n## %s\n\n| Tropa | Soldados | Victorias | Bajas propias | Bajas enemigas | Cambio desde la referencia |\n|---|---|---|---|---|---|\n" % title
		for k in ARMY.UNITS:
			var key: String = mode + ":" + k
			var r: Dictionary = res[key]
			var diff := "sin referencia"
			if old.has(key):
				var o: Dictionary = old[key]
				if int(o["n"]) == int(r["n"]) and int(o["wins"]) == int(r["wins"]) and absf(o["lost"] - r["lost"]) < 0.05 and absf(o["killed"] - r["killed"]) < 0.05:
					diff = "igual"
				else:
					changes += 1
					diff = "antes: %d soldados, %d victorias, %.1f y %.1f bajas" % [int(o["n"]), int(o["wins"]), o["lost"], o["killed"]]
			out += "| %s | %d | %d de %d | %.1f | %.1f | %s |\n" % [ARMY.UNITS[k]["name"], r["n"], r["wins"], SEEDS.size(), r["lost"], r["killed"], diff]
	print(out)
	print("SIM OK, cambios: ", changes)
	FileAccess.open(REPORT, FileAccess.WRITE).store_string(out)
	if old.is_empty() or "guardar" in OS.get_cmdline_user_args():
		FileAccess.open(BASE, FileAccess.WRITE).store_string(JSON.stringify(res, "\t"))
