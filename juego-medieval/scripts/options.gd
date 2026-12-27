extends RefCounted
## Ventana de opciones: volumen, sensibilidad del ratón, pantalla completa y sombras.

const Art = preload("res://scripts/art.gd")
const ARMY = preload("res://scripts/army.gd")


static func open(parent: Node, in_game := true) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	parent.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Art.panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 440
	panel.add_child(box)
	var t := Label.new()
	t.text = "Opciones"
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", Color(0.9, 0.75, 0.4))
	box.add_child(t)
	var s = SFX.settings
	_slider(box, "Volumen de la música", 0, 100, 5, s["music"], func(v): s["music"] = v)
	_slider(box, "Volumen de los efectos", 0, 100, 5, s["sfx"], func(v): s["sfx"] = v)
	_slider(box, "Sensibilidad del ratón", 0.3, 2.5, 0.1, s["sens"], func(v): s["sens"] = v)
	_check(box, "Pantalla completa", s["fullscreen"], func(v): s["fullscreen"] = v)
	_check(box, "Modo rendimiento: menos soldados, menos árboles y sin efectos avanzados de luz (para ordenadores modestos)", s.get("low", false), func(v): s["low"] = v)
	_check(box, "Mostrar consejos la primera vez que ves algo", s.get("tips", true), func(v): s["tips"] = v)
	_check(box, "Sombras (desactívalas si el juego va lento; se aplica al cambiar de escena)", s["shadows"], func(v): s["shadows"] = v)
	_check(box, "Terreno detallado (barro, roderas y colinas; desactívalo si la aldea no carga o va lenta)", s.get("terreno", true), func(v): s["terreno"] = v)
	var eq := Button.new()
	eq.text = "Equilibrio de las tropas" if in_game else "Equilibrio de las tropas (carga antes una partida)"
	eq.disabled = not in_game
	eq.custom_minimum_size.y = 36
	eq.pressed.connect(func(): _balance(parent))
	box.add_child(eq)
	var b := Button.new()
	b.text = "Cerrar"
	b.custom_minimum_size.y = 36
	b.pressed.connect(func():
		SFX.save_settings()
		layer.queue_free())
	box.add_child(b)


## Deslizadores de vida, daño, coste y velocidad de cada tropa. Se guardan con la partida.
static func _balance(parent: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 51
	parent.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Art.panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var t := Label.new()
	t.text = "Equilibrio de las tropas"
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", Color(0.9, 0.75, 0.4))
	box.add_child(t)
	var info := Label.new()
	info.text = "Vida, daño y velocidad cambian también en las tropas enemigas. Se aplica en la próxima batalla y se guarda con tu partida."
	box.add_child(info)
	var grid := GridContainer.new()
	grid.columns = 1 + ARMY.TUNABLE.size()
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for k in ARMY.UNITS:
		var u: Dictionary = ARMY.unit(k)
		var n := Label.new()
		n.text = u["name"]
		n.add_theme_color_override("font_color", Color(0.9, 0.75, 0.4))
		grid.add_child(n)
		for s in ARMY.TUNABLE:
			var cell := VBoxContainer.new()
			cell.custom_minimum_size.x = 190
			grid.add_child(cell)
			_slider(cell, s[1], s[2], s[3], s[4], u["cost"]["oro"] if s[0] == "oro" else u[s[0]], func(v): ARMY.tune(k, s[0], v))
	var r := Button.new()
	r.text = "Volver a los valores de siempre"
	r.custom_minimum_size.y = 36
	r.pressed.connect(func():
		GS.data.erase("balance")
		layer.queue_free()
		_balance(parent))
	box.add_child(r)
	var b := Button.new()
	b.text = "Cerrar"
	b.custom_minimum_size.y = 36
	b.pressed.connect(layer.queue_free)
	box.add_child(b)


static func _slider(box: VBoxContainer, text: String, lo: float, hi: float, step: float, val, cb: Callable) -> void:
	var l := Label.new()
	box.add_child(l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = float(val)
	l.text = "%s: %s" % [text, str(sl.value)]
	sl.value_changed.connect(func(v):
		cb.call(v)
		l.text = "%s: %s" % [text, str(v)]
		SFX.apply_settings())
	box.add_child(sl)


static func _check(box: VBoxContainer, text: String, val: bool, cb: Callable) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = val
	c.toggled.connect(func(v):
		cb.call(v)
		SFX.apply_settings())
	box.add_child(c)
