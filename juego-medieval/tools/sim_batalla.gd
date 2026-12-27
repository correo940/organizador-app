extends "res://scripts/battle.gd"
## Batalla real del juego, sin jugador ni capitán enemigo y con el ejército rival fijado (ver sim.gd).

var foe_army := {}
var battle_seed := 0
var finished := false


func _ready() -> void:
	super()
	# Al cargar modelos por primera vez se gastan números al azar: se fija de nuevo antes de luchar.
	seed(battle_seed)
	pl["alive"] = false
	for u in units.filter(func(x): return x["team"] == 1):
		u["a"].queue_free()
		units.erase(u)
	enemy_reserve.clear()
	champion = null
	duel_offer = 0.0
	var foes := []
	for k in ARMY.ORDER:
		for n in int(foe_army.get(k, 0)):
			foes.append(k)
	enemy_total = foes.size()
	for i in foes.size():
		if i >= MAX_ACTIVE:
			enemy_reserve.append(foes[i])
		else:
			_spawn(foes[i], 1, Vector3(-12 + (i % 10) * 2.6, 0, -14 - (i / 10) * 2.4 - (8.0 if foes[i] == "arquero" else 0.0)))
	_set_order(0)


func _process(delta: float) -> void:
	super(delta)
	# Los refuerzos también cargan.
	for u in units:
		if u["team"] == 0:
			u["order"] = 0
	if _count(0, false) + ally_reserve.size() == 0:
		_end(false)


func _end(_victory: bool) -> void:
	over = true
	finished = true
