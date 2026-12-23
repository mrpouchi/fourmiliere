extends "res://tools/shots/ui_base.gd"
## One screen over its real background: --screen=title help choose pause empty dead won,
## --ant=0..6 for the choice, --focus=id to put the cursor somewhere.

const Run := preload("res://src/sim/run.gd")
const Screens := preload("res://src/ui/screens.gd")
const Touch := preload("res://src/ui/touch.gd")
const Diorama := preload("res://src/view/diorama.gd")
const Mats := preload("res://src/kit/mats.gd")
const Content := preload("res://src/sim/content.gd")
const LOOT := ["split", "gland", "corrode", "wings", "carapace", "bounce", "sticky", "heavy", "orbit", "firefly", "spores", "sucre", "homing", "ambre", "trefle", "double", "pollen", "ecorce"]


class FakeSave:
	var muted := false
	var unlocked := {}


var screens: Screens
var scene: Diorama
var world: Node3D
var what := ""


func build(root: Node3D, st) -> void:
	what = arg("screen", "title")
	world = root
	super(root, st)


func _backdrop() -> void:
	if not what in ["title", "help", "choose"]:
		super()
		return
	scene = Diorama.new()
	world.add_child(scene)
	if what == "choose":
		scene.choose(Content.CHAR_IDS[int(arg("ant", "0"))])
	else:
		scene.title()


func fill() -> void:
	Touch._used = phone
	var save := FakeSave.new()
	for id: String in Content.ITEMS:
		if not id in Content.LOCKED or id in ["corrode", "honeypot"]:
			save.unlocked[id] = true
	screens = Screens.new()
	screens.size = layer.size
	layer.add_child(screens)
	screens.setup(icons, save)
	match what:
		"title":
			screens.show_title()
		"help":
			screens.show_title()
			screens._on_asked(&"help", null)
		"choose":
			screens.show_choose(Content.CHAR_IDS, int(arg("ant", "0")))
		"pause", "empty":
			screens.show_pause(_run(what == "pause"))
		"dead", "won":
			var run := _run(true)
			run.new_unlocks.assign(["corrode", "honeypot"] if what == "dead" else ["puddle"])
			screens.show_results(run, what == "won")
	var focus := arg("focus")
	if focus != "":
		screens._page.focus = focus


func _run(full: bool) -> Run:
	var run := Run.new("cracheuse" if what != "won" else "reine", 48213, {}, Callable())
	if full:
		var many := int(arg("items", "11"))
		run.items.assign((LOOT if many <= LOOT.size() else Content.ITEMS.keys()).slice(0, many))
		run.active = {"id": "bomb", "charge": 1, "max": 2}
		run.transforms.assign(["venin"])
		run.t = 872.0
		run.score = 1840
		run.floor_n = 2
		run.stats.merge({"kills": 87, "rooms": 14, "max_workers": 9 if what == "won" else 0}, true)
	return run


func frame(_i: int, _t: float) -> void:
	if scene != null:
		scene.update(1.0 / 60.0, studio.cam, layer.size)
		Mats.set_lights(scene.lights())
