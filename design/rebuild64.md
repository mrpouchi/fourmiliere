# Fourmilière 64: rebuild contract

The whole game rewritten, everything made by code: models, textures, font, icons, logo, music and
sounds. No imported asset of any kind (no PNG, TTF, MP3, GLB). Look: a clean, high-resolution take on
the 1996 console: chunky low-poly models, vertex-colour paint, per-vertex light, sphere-mapped gloss,
small blurry textures, coloured fog. Smooth and readable, never pixelated, never a flat-shaded
"low-poly asset pack", never a grey-box prototype. Rules and balance come from the previous version
(`git show 809484a:src/game/game.gd`, `content.gd`, `data/config.json`, `design/game-brief.md`).
The game stays original: no names, characters, art or sound that recall an existing game.

## Quality bar
The user's words: "un jeu qui fait professionnel et non pas AI slop", "peu de trucs mais carré",
"tout parfait, presque une version finale", "je veux des pattes qui bougent".
- Readable silhouette first: every creature recognisable in black at 70 px, from above at 45 degrees.
- Three-tone paint (dark underside, base, light top) plus one accent; painted occlusion in creases;
  gloss on shells, none on earth. Eyes: big, glossy, with a white glint.
- Everything alive moves: breathing, antennae, secondary motion with springs, planted feet that step.
- Wind-up, hit and recovery exist for every attack. Nothing pops in or out: scale, squash or dissolve.
- No bare primitive (a plain sphere, box or cylinder) may be recognisable as such on screen.
- French texts keep every accent and are short.

## Units and axes
| | Simulation | View |
|---|---|---|
| Length | 16 units = 1 tile; room 272 x 144 | 1 unit = 1 tile; room x 0..17, z 0..9, y up |
| Position | `Vector2(x, y)`, y grows toward the camera | `Vector3(x / 16, 0, y / 16)` |
| Direction | angle `dir`, 0 = +x, PI/2 = +y (toward camera) | `rotation.y = -dir - PI / 2` (models face -Z) |

Camera: pitch about 47 degrees, fov 30, the whole room always visible, north wall far, south wall near.

## Files and owners (stay inside your files)
| Files | Role |
|---|---|
| `src/kit/` | done: `mesh_kit.gd` (geometry), `pal.gd` (all colours), `tex.gd`, `mats.gd` (materials), shaders in `src/shaders/` |
| `src/sim/` + `data/config.json` + `tests/` | rules; never references a node, a colour or a sound |
| `src/view/rig.gd`, `src/view/legs.gd` | done: base of every animated model |
| `src/view/models/ant.gd`, `worker.gd`, `familiar.gd`, `merchant.gd` | our side |
| `src/view/models/termite.gd` (done, example), `nasute.gd`, `beetle.gd`, `spider.gd`, `wasp.gd`, `gnat.gd`, `worm.gd`, `roller.gd` | enemies |
| `src/view/models/centi.gd`, `rhino.gd`, `tqueen.gd`, `mantis.gd`, `wqueen.gd` | bosses |
| `src/view/models/items.gd`, `src/view/loot_view.gd`, `src/view/icons.gd` | 50 items, pickups, pedestals, chests, icons |
| `src/view/room_mesh.gd`, `src/view/room_view.gd`, `src/view/props.gd` | rooms |
| `src/view/fx.gd`, `src/view/fx/` | effects, projectiles, ground marks |
| `src/ui/type.gd` | the font, drawn by code; 3D letters for the logo |
| `src/ui/hud.gd`, `src/ui/screens.gd`, `src/ui/paint.gd`, `src/ui/touch.gd` | interface |
| `src/audio/` | synthesiser, sounds, music |
| `src/main.gd`, `src/save.gd`, `src/view/stage.gd`, `src/view/actors.gd`, `src/view/diorama.gd` | integration (lead only) |

House rules: no `class_name` (use `const X := preload(...)`), typed GDScript, tabs, doc comment `##` on
every public function and at the top of every file, no file over about 700 lines, no TODO, no dead
code, no autoload. Colours come from `Pal` (add a constant only if you own the need; never edit
another constant). Do not edit files you do not own: if the kit lacks something, build it in your own
file and say so in your report. Never run git commands that change state.

Background work goes through `src/kit/jobs.gd` only (`Jobs.run(callable) -> id`, `Jobs.is_done(id)`, `Jobs.wait(id)`), never
`WorkerThreadPool` or `Thread` directly: a task that nobody waited for crashes Godot 4.7.2 at exit and shows the user a crash
window. A task longer than 0.2 s checks `Jobs.stopping` often and returns early. If a script of yours ends with exit code 134 or
prints `handle_crash`, stop and find out why before running it again.

## Seeing your work
`tools/shot.sh res://tools/shots/<yours>.gd /abs/out.png [--size=WxH --frames=N --every=N --count=N]`
renders a studio scene to PNG (see `tools/shots/hero.gd`, `room.gd`). `--count=9 --every=6` gives a
contact sheet of motion. Look at the PNG with Read, zoom by moving the camera, fix, repeat until it is
good. Judge at game scale too: in game one tile is about 62 px wide at 1152 x 648. Put your own scenes
in `tools/shots/`, your PNGs in your scratch directory. Any `SCRIPT ERROR` printed is yours to fix.

## Simulation state (what the view reads)
`src/sim/run.gd`, `extends RefCounted`:
```gdscript
signal cue(name: StringName, at: Vector2, data: Dictionary)   # every moment worth seeing or hearing
func _init(char_id: String, run_seed: int, unlocked: Dictionary, on_save: Callable)
func step(dt: float) -> void
var input    # src/sim/run_input.gd: move: Vector2, aim: bool, cursor: Vector2, clicked, dash, lay, active: bool
var t: float; var seed_value: int; var char_id: String; var floor_n: int; var score: int
var food: int; var keys: int; var items: Array[String]; var transforms: Array[String]; var mods: Dictionary
var active   # null or {id: String, charge: int, max: int}
var queen; var workers: Array; var familiars: Array; var enemies: Array; var boss; var wall; var target
var shots: Array; var eshots: Array; var waves: Array; var webs: Array; var puddles: Array; var silk: Array; var hatching: Array
var room; var rooms: Array
var trans    # null or {from: Room, to: Room, dir: "n|s|w|e", t: 0..1}   room change, 0.35 s
var fade     # null or {t: 0..1.2}   floor change, the new floor starts at 0.6
var dying: float; var win_t: float; var won: bool; var over: bool
var banners: Array   # {title, sub, tone: "gold|red|teal|purple|r0..r4", t, dur}; the first one shows
var stats: Dictionary; var new_unlocks: Array
var rage_t: float; var shield_t: float
func hint_text() -> String; func lay_cost() -> int; func worker_cap() -> int; func near_offer() # pedestal within 26 units or null
```
Actors (all have `id: int` unique in the run, `pos: Vector2`, `dir: float`, `walk: float` phase):
- **Queen** `r, hp, max_hp` (half hearts), `inv, dash_t, dash_cd, dash_max, fire_cd, speed` (units/s)
- **Worker** `kind` soldier kamikaze nurse carrier honeypot; `hp, inv, bite` (0.12 s after a bite), `atk, regrow, temp, speed`
- **Familiar** `kind` spitter aphid firefly; `cd`
- **Enemy** `kind, r, hp, max_hp, state: StringName, state_t, state_d` (elapsed and planned seconds, 0 = open),
  `tell` 0..1 (how close the next attack is, 0 = none), `phase` 1..3, `flash` (0.08 s after a hit), `slow_t, corrode_t`,
  `spawn_t, spawn_d, champ, boss, armor, fly, under, name, speed, dead`; centi: `segs: Array` of `{pos, dir}`
- States: termite walk wind charge; nasute walk aim; beetle walk rear; spider pause hop; wasp fly wind charge; gnat fly;
  worm under up; roller roll rest; centi roam wind lunge; rhino aim charge stun; tqueen idle cast; mantis walk leap; wqueen hover dive
- **wall** (cracked secret wall): an Enemy with `kind = "wall"`, `done`, `hit_t`
- shot `{id, pos, vel, dmg, life, kind: ""|"fire", big: bool, amber: bool, venom: bool}`; eshot `{id, pos, vel, kind: "glue|venom"}`
- wave `{id, pos, r, max}` ring growing from r to max; web `{id, pos, r, life}`; puddle `{id, pos, r, life, dur}`; silk `{id, pos, r, life, dur}`; hatching `{id, pos, t, dur}`
- **Room** `id, gx, gy, floor_n, type` start normal treasure shop boss challenge secret curse; `doors: {dir: Room}`, `cleared, visited, seen, revealed, hidden, depth`,
  `grid: Array[String]` 9 rows of 17 (R rock, M mushroom, . floor), `pickups` `{id, kind: food bigfood heart egg key, pos, t}`,
  `pedestals` `{id, kind: item|shop, what: item heart egg key, item, price, pos, sold}`, `chests` `{id, pos, open}`, `traps` `{pos, kind: spike|honey}`,
  `merchant: Vector2 or null, trapdoor: bool` (at 136, 96), `secret_dir, secret_open, boss_kind`; `func door_open(dir) -> bool`

### Cues
`name | data` (at = where):
spit {dir, kind, big} · acid {kind, big} (a shot ends) · hit {kind} (an enemy takes acid) · kill {kind, boss, champ, enemy} · worker_died {kind} ·
hurt {} · worker_hurt {} · rage {} · dash {dir} · step_dust {} · glue {dir} · slam {} · boom {radius} · spores {} · heal {} · gold {} · hatch {} · lay {} ·
pickup {kind} · item {id, rarity} · transform {family} · unlock {id} · buy {what} · denied {} · chest {} · wall {} · secret {dir} · target {} · click {ok} ·
door_open {} · door_close {} · room {type} · room_clear {} · wave {n} · boss {kind} · boss_down {kind} · burrow {} · emerge {} · web {} · leap {} · land {} · roll_bounce {} ·
shield {} · shield_end {} · honeyrain {} · active {id} · shake {power 0..1} · fall {} · floor {n} · death {} · over {} · win {}

## Pose contract
`rig.pose(s, dt)` is called every frame. Keys are always present:
`speed` tiles/s · `walk` phase in radians · `turn` yaw rate rad/s · `state` StringName · `k` 0..1 progress through the state ·
`tell` 0..1 · `phase` · `hp` 0..1 · `look` yaw of the target relative to the body (0 when none) · `spawn` 1..0 while appearing ·
`dead` 0..1 death animation (0 = alive; lasts `rig.death_time`) · `act` 1..0 pulse just after an action (spit, bite, throw) · `slow` bool · `champ` bool.
Ant only: `dash` bool, `hurt` 1..0, `win` bool, `crumb` bool. Worker only: `atk`, `regrow` bool. Centi only: `segs` array of `[Vector3 world, yaw]`.
The rig handles: its height above ground (flyers hover themselves), spawn and death animation in its own style (legs curl, wings fall, shell cracks),
`legs.update(dt)`. The caller handles: position, yaw, contact shadow (`rig.shadow` = Vector2 width, length in tiles), hit flash, tints, dissolve in the last third of death.
`rig.size` scales the model; build at natural proportions, then set it so the body covers the collision radius (r / 16 tiles) and reads well.
Budget: about 2500 triangles and 25 parts for a small creature, 9000 and 60 for a boss; meshes through `shared()` so copies cost nothing.

## View modules (called by the stage)
- `room_view.gd extends Node3D`: `build(room, run)`, `update(run, dt)`, `lights() -> Array` of `[Vector3, radius, Color, energy]`, `cue(name, at, data)`
- `loot_view.gd extends Node3D`: `build(room, run)`, `update(run, dt)`, `lights()`, `cue(...)`: pedestals, offers, chests, pickups
- `fx.gd extends Node3D`: `update(run, dt, alpha)`, `cue(...)`, `lights()`, `clear()`: shots, eshots, waves, webs, puddles, silk, eggs, particles
- `items.gd`: `static make(id: String) -> Node3D` for the 50 items and `food bigfood heart egg key`: fits a 0.8 tile box, origin at its centre, front +Z tilted up
- `icons.gd extends Node`: `bake() -> void` (awaitable, once), `icon(id: String) -> Texture2D` 128 px transparent, for items, pickups, and `heart_half heart_empty worker`
- `type.gd`: `static font() -> Font`, `static title_mesh(text: String) -> ArrayMesh`
- `hud.gd extends Control`: `setup(icons)`, `begin(run)` (new run: reset), `update(run, dt)`, `cue(...)`
- `screens.gd extends Control`: title, choose, pause, results; `setup(icons, save)` (`save.muted: bool`, `save.unlocked: Dictionary`, see `src/save.gd`);
  signals `choose` (title: play pressed; results: change ant), `browse(index: int)` (another ant is shown), `start(char_id: String)`, `resume`, `again` (same ant), `quit_run` (back to title),
  `quit_game`, `mute` (toggle asked), `sound(name: StringName)` (move, confirm, back, start: the caller plays it);
  `show_title()`, `show_choose(ids, index)`, `show_pause(run)`, `show_results(run, won)`, `hide_all()`. It handles its own keys while visible and marks them handled. P or Esc during play is handled by main.
- `touch.gd extends Control`: `setup(icons)`, `active: bool` (true after a first touch), `read(input)` (fills move, aim, dash, lay, active), `aim_point() -> Vector2` (screen position of the aiming finger)
- The 3D scenes behind title and choice: `src/view/diorama.gd` (lead). Title: the logo fills x 20..80 %, y 12..42 % of the picture, ants march at y 62..75 %. Choice: the ant stands at x 38..62 %, y 35..78 %.
- `audio.gd extends Node`: `setup()`, `cue(name, at, data)`, `ui(name)`, `music(track)` in title floor1 floor2 floor3 boss final shop over win, `set_muted(bool)`, `set_paused(bool)` (low-pass and lower music), `duck(seconds)`
