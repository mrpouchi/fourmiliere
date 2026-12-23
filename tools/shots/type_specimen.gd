extends RefCounted
## Specimen of the typeface. Pages (environment variable PAGE): glyphs, text, edge, kern, label (real Labels, wrapped),
## big (TEXT, lines split by |, at PX pixels).
const Type := preload("res://src/ui/type.gd")
const Pal := preload("res://src/kit/pal.gd")

const ROWS := ["ABCDEFGHIJKLMN", "OPQRSTUVWXYZŒÆ", "abcdefghijklmnop", "qrstuvwxyzœæ&@#%", "0123456789+×÷=/*°", "àâäçéèêëîïôöùûüÿ", "ÀÂÄÇÉÈÊËÎÏÔÖÙÛÜŸ", ".,;:!?…·'’\"“”«»()[]", "-–—←→↑↓$<>|\\^~`{}"]
var font: Font


func build(_root: Node3D, st) -> void:
	var t0 := Time.get_ticks_msec()
	font = Type.font()
	print("saved font in ", Time.get_ticks_msec() - t0, " ms")
	var c := Control.new()
	c.size = st.view.size
	st.view.add_child(c)
	if OS.get_environment("PAGE") == "label":
		_labels(c)
		return
	c.draw.connect(_draw.bind(c, OS.get_environment("PAGE")))


## Item cards as the interface shows them: Label nodes, wrapped, some with an outline.
func _labels(c: Control) -> void:
	var back := ColorRect.new()
	back.color = Pal.UI_BG
	back.size = c.size
	c.add_child(back)
	var texts := [["Acide qui ronge", "L'acide fond les armures : la cible prend +50% de dégâts pendant 3 s."], ["Phéromone d'encerclement", "Ta cible est ralentie quand l'essaim l'attaque."],
		["Oeufs de feu", "Une kamikaze en plus. Explosions plus grosses, repousse 2 fois plus vite."], ["Écorce", "Plus longue invincibilité après un coup."],
		["Gelée royale", "Pondre coûte 3, et chaque œuf donne des jumelles."], ["Mue", "Une fois par étage, un coup mortel te laisse à un demi-cœur."],
		["Tempête acide", "Toutes les 3 s en combat, 8 gouttes partent autour de toi."], ["Trèfle", "Plus de miettes, et 2 fois plus de coffres."], ["Pluie de miel", "Objet actif : tous les ennemis ralentis 4 s, et un demi-cœur rendu."]]
	for i in texts.size():
		var at := Vector2(20 + (i % 3) * 372, 20 + floorf(i / 3.0) * 205)
		var panel := ColorRect.new()
		panel.color = Pal.UI_BG_LIGHT if i < 6 else Pal.JADE
		panel.position = at
		panel.size = Vector2(350, 185)
		c.add_child(panel)
		var y := 12.0
		for part in 2:
			var l := Label.new()
			l.text = texts[i][part]
			l.add_theme_font_override(&"font", font)
			l.add_theme_font_size_override(&"font_size", 24 if part == 0 else [15, 18, 18][floori(i / 3.0)])
			l.add_theme_color_override(&"font_color", Pal.RARITY[i % 5] if part == 0 else Pal.UI)
			if i >= 6:
				l.add_theme_constant_override(&"outline_size", 10)
				l.add_theme_color_override(&"font_outline_color", Pal.UI_BG)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.position = Vector2(16, y)
			l.size = Vector2(318, 0)
			panel.add_child(l)
			y += l.get_line_count() * l.get_line_height() + 8.0


func _line(c: Control, at: Vector2, text: String, size: int, col := Pal.UI, edge := 0) -> void:
	if edge > 0:
		c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Pal.UI_BG)
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw(c: Control, page: String) -> void:
	var s := c.size
	c.draw_rect(Rect2(Vector2.ZERO, s), Pal.UI_BG)
	match page:
		"text":
			var y := 26.0
			for k: int in [14, 15, 16, 18, 24, 40]:
				for t: String in ["L'acide fond les armures : la cible prend +50% de dégâts pendant 3 s.", "Une fois par étage, un coup mortel te laisse à un demi-cœur. Où ça ? Là-bas !"]:
					_line(c, Vector2(20, y), t, k)
					y += k * 1.35
				y += 6.0
			_line(c, Vector2(20, y + 60), "Mère de la colonie", 90, Pal.GOLD, 14)
		"big":
			var y := 110.0
			for t: String in OS.get_environment("TEXT").split("|"):
				_line(c, Vector2(20, y), t, int(OS.get_environment("PX")))
				y += int(OS.get_environment("PX")) * 1.12
		"edge":
			var y := 40.0
			for k: int in [15, 24, 40]:
				var x := 20.0
				for e: int in [2, 4, 6, 8, 12]:
					c.draw_rect(Rect2(x - 8, y - k, 210, k * 1.5), Pal.JADE)
					_line(c, Vector2(x, y), "Gelée %d" % e, k, Pal.UI, e)
					x += 218
				y += k * 2.4
		"kern":
			var y := 60.0
			for t: String in ["AVATAR To Te Ta Ty Yo Ye LT L'é L'A d'Or", "Vélo Wapiti P. F. r. r, y. « Où ? » f' l'œuf", "1/7 3/12 10:45 +25% ×2 (à) [E] n'a s'il", "nnonoonn HHOHOOHH HnHoH minimum illisible"]:
				_line(c, Vector2(20, y), t, 48)
				y += 62
			for t: String in ["Fourmilière Moissonneuse Légionnaire Tisserande", "Étage 2 - Les galeries humides · Salle secrète", "Phéromone d'encerclement Kamikaze Gelée royale"]:
				_line(c, Vector2(20, y), t, 34)
				y += 46
		_:
			var y := 84.0
			for t: String in ROWS:
				var x := 24.0
				for ch: String in t:
					_line(c, Vector2(x, y), ch, 66)
					x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x + 14.0
				y += 88
