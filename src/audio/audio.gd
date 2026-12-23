extends Node
## Everything heard: music with cross-fades, sounds with a pool of voices, and the buses they go through.
## Example: [code]audio.setup(); audio.music(&"title"); audio.cue(&"spit", pos, {})[/code]
## Music and sounds are synthesised by [code]bank.gd[/code]; until one is ready, asking for it is silent
## and the music starts by itself as soon as it can.

const Bank := preload("res://src/audio/bank.gd")
const Catalog := preload("res://src/audio/sfx/catalog.gd")

const MUSIC_DB := -3.0                 # volumes of the three buses
const SFX_DB := 0.0
const UI_DB := 0.0
const PAUSE_DB := -7.0                 # how much quieter the music is while paused
const PAUSE_CUTOFF := 650.0
const OPEN_CUTOFF := 15000.0
const DUCK_DB := -11.0
const FADE := 1.2                      # seconds of a music cross-fade
const DUCK_IN := 0.06
const DUCK_OUT := 0.7
const VOICES := 20
const PAN_STEPS := [-0.36, -0.18, 0.0, 0.18, 0.36]
const ROOM_WIDTH := 272.0
const DUCKS := {&"transform": 2.0, &"boss_down": 2.2, &"death": 2.6, &"boss": 1.6, &"win": 2.4, &"secret": 1.2}
## Tracks that pick up where they stopped; the others always start from the top.
const RESUMED: Array[StringName] = [&"floor1", &"floor2", &"floor3"]


## One player of the pool and what it is busy with.
class Voice:
	var player: AudioStreamPlayer
	var rank := 0
	var since := 0.0


var _bank: Bank
var _voices: Array[Voice] = []
var _players := {}                     # track -> AudioStreamPlayer
var _levels := {}                      # track -> 0..1 in its cross-fade
var _positions := {}                   # track -> seconds, for the resumed ones
var _track := &""
var _next_take := {}                   # sound -> index of the take to play next
var _last := {}                        # sound -> time it last started
var _time := 0.0
var _duck_left := 0.0
var _duck := 0.0                       # 0..1
var _calm := 0.0                       # 0 playing, 1 paused
var _paused := false
var _filter: AudioEffectLowPassFilter
var _dice := RandomNumberGenerator.new()


## Creates the buses and voices, and starts making or loading the audio. Call once, inside the tree.
func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in VOICES:
		var v := Voice.new()
		v.player = AudioStreamPlayer.new()
		add_child(v.player)
		_voices.append(v)
	_bank = Bank.new()
	add_child(_bank)
	_bank.track_ready.connect(_on_track_ready)
	_bank.start()


## Plays what a simulation cue deserves, a little to the side where it happens.
func cue(cue_name: StringName, at: Vector2, data: Dictionary) -> void:
	if DUCKS.has(cue_name):
		duck(DUCKS[cue_name])
	var pan := clampf(at.x / ROOM_WIDTH, 0.0, 1.0)
	_play(Catalog.sound_for(cue_name, data), StringName("Pan%d" % roundi(pan * (PAN_STEPS.size() - 1))))


## Plays an interface sound: move, confirm, back or start.
func ui(sound: StringName) -> void:
	_play(StringName("ui_%s" % sound), &"Ui")


## Cross-fades to a track: title floor1 floor2 floor3 boss final shop over win; &"" fades to silence.
func music(track: StringName) -> void:
	if track == _track:
		return
	_track = track
	if track == &"":
		return
	if _bank.tracks.has(track):
		_start(track)
	else:
		_bank.hurry(track)


## Switches everything off or on.
func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)


## Muffles and lowers the music while the game is paused.
func set_paused(paused: bool) -> void:
	_paused = paused


## Lowers the music for [param seconds] so that a big moment is heard.
func duck(seconds: float) -> void:
	_duck_left = maxf(_duck_left, seconds)


## Whether all tracks and sounds are in memory.
func is_ready() -> bool:
	return _bank.is_done()


func _process(dt: float) -> void:
	_time += dt
	_fade(dt)
	_duck_left -= dt
	_duck = move_toward(_duck, 1.0 if _duck_left > 0.0 else 0.0, dt / (DUCK_IN if _duck_left > 0.0 else DUCK_OUT))
	_calm = move_toward(_calm, 1.0 if _paused else 0.0, dt / 0.25)
	var bus := AudioServer.get_bus_index(&"Music")
	AudioServer.set_bus_volume_db(bus, MUSIC_DB + DUCK_DB * smoothstep(0.0, 1.0, _duck) + PAUSE_DB * _calm)
	_filter.cutoff_hz = OPEN_CUTOFF * pow(PAUSE_CUTOFF / OPEN_CUTOFF, _calm)
	AudioServer.set_bus_effect_enabled(bus, 0, _calm > 0.0)


# ---- Music -------------------------------------------------------------------------------
func _on_track_ready(track: StringName) -> void:
	if track == _track:
		_start(track)


func _start(track: StringName) -> void:
	if not _players.has(track):
		var p := AudioStreamPlayer.new()
		p.stream = _bank.tracks[track]
		p.bus = &"Music"
		p.volume_db = -80.0
		add_child(p)
		_players[track] = p
	if not _players[track].playing:
		# the first notes of a track must not be lost in the fade, unless another one is still leaving
		_levels[track] = 0.0 if _is_music_playing() else 1.0
		_players[track].play(_positions.get(track, 0.0))


func _is_music_playing() -> bool:
	return _players.values().any(func(p: AudioStreamPlayer) -> bool: return p.playing)


# Equal-power fades: the sum stays steady while one track replaces another.
func _fade(dt: float) -> void:
	for track: StringName in _players:
		var p: AudioStreamPlayer = _players[track]
		if not p.playing:
			continue
		_levels[track] = move_toward(_levels[track], 1.0 if track == _track else 0.0, dt / FADE)
		p.volume_db = linear_to_db(maxf(0.0001, sin(_levels[track] * PI * 0.5)))
		if _levels[track] == 0.0 and track != _track:
			if track in RESUMED:
				_positions[track] = p.get_playback_position()
			p.stop()


# ---- Sounds ------------------------------------------------------------------------------
func _play(sound: StringName, bus: StringName) -> void:
	var takes: Array = _bank.sounds.get(sound, [])
	if takes.is_empty():
		return
	var spec: Dictionary = Catalog.SOUNDS[sound]
	if _time - _last.get(sound, -9.0) < spec.gap:
		return
	var v := _free_voice(spec.rank)
	if v == null:
		return
	var take: int = _take(sound, takes.size())
	_last[sound] = _time
	v.rank = spec.rank
	v.since = _time
	v.player.stream = takes[take]
	v.player.bus = bus
	v.player.pitch_scale = pow(2.0, _dice.randf_range(-spec.bend, spec.bend) / 12.0)
	v.player.volume_db = _dice.randf_range(-1.5, 0.0) if spec.bend > 0.0 else 0.0
	v.player.play()


# Takes follow each other. Crumbs climb their little scale only while they come in quick succession.
func _take(sound: StringName, count: int) -> int:
	var take: int = _next_take.get(sound, 0)
	if sound == &"food":
		take = take if _time - _last.get(sound, -9.0) < 0.6 else 0
		_next_take[sound] = mini(take + 1, count - 1)
	else:
		_next_take[sound] = (take + 1) % count
	return take


# A silent voice, or the oldest one among those that matter least and no more than the newcomer.
func _free_voice(rank: int) -> Voice:
	var best: Voice = null
	for v in _voices:
		if not v.player.playing:
			return v
		if v.rank <= rank and (best == null or v.rank < best.rank or (v.rank == best.rank and v.since < best.since)):
			best = v
	return best


# ---- Buses -------------------------------------------------------------------------------
# Master (limiter) <- Music (low-pass for the pause), Ui, Sfx (small room) <- Pan0..4
func _make_buses() -> void:
	_filter = AudioEffectLowPassFilter.new()
	_filter.cutoff_hz = OPEN_CUTOFF
	var room := AudioEffectReverb.new()
	room.room_size = 0.35
	room.damping = 0.7
	room.spread = 0.8
	room.hipass = 0.25
	room.dry = 1.0
	room.wet = 0.07
	var guard := AudioEffectHardLimiter.new()
	guard.ceiling_db = -1.0
	_add_bus(&"Music", &"Master", MUSIC_DB, _filter)
	_add_bus(&"Ui", &"Master", UI_DB, null)
	_add_bus(&"Sfx", &"Master", SFX_DB, room)
	for i in PAN_STEPS.size():
		var side := AudioEffectPanner.new()
		side.pan = PAN_STEPS[i]
		_add_bus(StringName("Pan%d" % i), &"Sfx", 0.0, side)
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, guard)


func _add_bus(bus_name: StringName, target: StringName, volume: float, effect: AudioEffect) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, target)
	AudioServer.set_bus_volume_db(i, volume)
	if effect != null:
		AudioServer.add_bus_effect(i, effect)
