extends Node
## Makes every track and sound in the background and hands them over as they get ready.
## The first launch synthesises them (title and interface first) and stores them in user://cache/audio;
## later launches read them back. A stored file is named after what it was made from, so a changed score
## is made again; raise [constant VERSION] when an instrument or a sound recipe changes.

signal track_ready(track: StringName)

const Jobs := preload("res://src/kit/jobs.gd")
const Dsp := preload("res://src/audio/synth/dsp.gd")
const Rack := preload("res://src/audio/synth/rack.gd")
const Score := preload("res://src/audio/music/score.gd")
const Mixer := preload("res://src/audio/music/mixer.gd")
const Catalog := preload("res://src/audio/sfx/catalog.gd")

const VERSION := 1
const FOLDER := "user://cache/audio"
const PIECES := 8                      # a track is mixed in this many parallel pieces
const BATCH := 5                       # recordings made by one job
const SCORES := {
	&"title": preload("res://src/audio/music/scores/title.gd").SCORE,
	&"floor1": preload("res://src/audio/music/scores/floor1.gd").SCORE,
	&"shop": preload("res://src/audio/music/scores/shop.gd").SCORE,
	&"boss": preload("res://src/audio/music/scores/boss.gd").SCORE,
	&"over": preload("res://src/audio/music/scores/over.gd").SCORE,
	&"floor2": preload("res://src/audio/music/scores/floor2.gd").SCORE,
	&"floor3": preload("res://src/audio/music/scores/floor3.gd").SCORE,
	&"final": preload("res://src/audio/music/scores/final.gd").SCORE,
	&"win": preload("res://src/audio/music/scores/win.gd").SCORE,
}

var tracks := {}                       # track -> AudioStreamWAV
var sounds := {}                       # sound -> Array of AudioStreamWAV, one per take

var _todo: Array[StringName] = []      # tracks still to make, in order
var _build := {}                       # the track being made: name, score, step, notes, parts
var _queue: Array[Callable] = []       # work waiting for a thread; each returns the callable to run here after it
var _running := {}                     # job id -> one-element Array that receives that callable
var _recordings := {}                  # instrument recordings shared by the tracks
var _sounds_left := 0
var _room := 2                         # jobs in flight; few, so that other work never waits long


## Starts loading or making everything. Tracks come in the order of [constant SCORES], sounds after the title.
func start() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var share: float = ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3)
	_room = maxi(2, int(OS.get_processor_count() * share)) + 1
	_todo.assign(SCORES.keys())
	_next_track()
	_pump()


## Makes a track before the others that are still waiting.
func hurry(track: StringName) -> void:
	if track in _todo:
		_todo.erase(track)
		_todo.push_front(track)


## Whether nothing is left to load or make.
func is_done() -> bool:
	return _queue.is_empty() and _running.is_empty() and _build.is_empty()


func _process(_dt: float) -> void:
	_pump()


# Collects finished jobs and gives the free places to the next ones.
func _pump() -> void:
	for id: int in _running.keys():
		if Jobs.is_done(id):
			Jobs.wait(id)
			var box: Array = _running[id]
			_running.erase(id)
			if not Jobs.stopping:
				box[0].call()
	while _running.size() < _room and not _queue.is_empty() and not Jobs.stopping:
		var work: Callable = _queue.pop_front()
		var box := [Callable()]
		_running[Jobs.run(func() -> void: box[0] = work.call(), "audio")] = box
	if is_done():
		_sweep()
		set_process(false)


# ---- Tracks ------------------------------------------------------------------------------
func _next_track() -> void:
	_build = {}
	if _todo.is_empty():
		_recordings.clear()
		return
	var track: StringName = _todo.pop_front()
	var score: Dictionary = SCORES[track]
	_build = {"name": track, "score": score, "left": 1}
	var path := _path(track)
	_queue.append(func() -> Callable:
		var data := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if data.size() == Mixer.total(score) * 4:
			return _deliver.bind(track, data)
		return _record.bind(Mixer.cut(score, PIECES)))


# Step 1: the instrument recordings this track lacks.
func _record(notes: Array) -> void:
	var score: Dictionary = _build.score
	_build.notes = notes
	var missing: Array[String] = []
	for list: Array in notes:
		for n: Score.Note in list:
			var key := Mixer.key_of(score, n)
			if not _recordings.has(key):
				_recordings[key] = null
				missing.append(key)
	_build.left = ceili(float(missing.size()) / BATCH)
	for from in range(0, missing.size(), BATCH):
		_queue.append(_record_batch.bind(missing.slice(from, from + BATCH)))
	if missing.is_empty():
		_mix()


func _record_batch(keys: Array) -> Callable:
	var made := {}
	for key: String in keys:
		if Jobs.stopping:
			break
		made[key] = Rack.render(key)
	return func() -> void:
		_recordings.merge(made, true)
		_build.left -= 1
		if _build.left == 0:
			_mix()


# Step 2: the pieces, each with its own reverb. They read a copy of the shelf of recordings that no
# later step writes to.
func _mix() -> void:
	var score: Dictionary = _build.score
	var shelf := _recordings.duplicate()
	var pieces := []
	pieces.resize(PIECES)
	_build.left = PIECES
	for k in PIECES:
		var notes: Array = _build.notes[k]
		_queue.append(func() -> Callable:
			var piece := Mixer.piece(score, notes, k, PIECES, shelf)
			return func() -> void:
				pieces[k] = piece
				_build.left -= 1
				if _build.left == 0:
					_join(pieces))


# Step 3: joins the pieces, stores the track and starts the next one.
func _join(pieces: Array) -> void:
	var score: Dictionary = _build.score
	var track: StringName = _build.name
	var parts := []
	parts.resize(PIECES)
	_build.left = PIECES
	for k in PIECES:
		_queue.append(func() -> Callable:
			var bytes := Mixer.finish(score, pieces, k)
			return func() -> void:
				parts[k] = bytes
				_build.left -= 1
				if _build.left == 0:
					var whole := PackedByteArray()
					for part: PackedByteArray in parts:
						whole.append_array(part)
					_store(_path(track), whole)
					_deliver(track, whole))


func _deliver(track: StringName, data: PackedByteArray) -> void:
	tracks[track] = Dsp.wav(data, true)
	track_ready.emit(track)
	if track == &"title":
		_load_sounds()
	_next_track()


# ---- Sounds ------------------------------------------------------------------------------
# All sounds share one file: for each take, its size then its samples.
func _load_sounds() -> void:
	var path := _path(&"sounds")
	_queue.append(func() -> Callable:
		var data := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		var found := _unpack(data)
		return _make_sounds if found.is_empty() else func() -> void: sounds = found)


func _make_sounds() -> void:
	_sounds_left = Catalog.SOUNDS.size()
	for sound: StringName in Catalog.SOUNDS:
		_queue.append(func() -> Callable:
			var takes := []
			for take: int in Catalog.SOUNDS[sound].takes:
				if not Jobs.stopping:
					takes.append(Dsp.to_wav(Catalog.render(sound, take)))
			return func() -> void:
				sounds[sound] = takes
				_sounds_left -= 1
				if _sounds_left == 0:
					_store(_path(&"sounds"), _pack()))


func _pack() -> PackedByteArray:
	var out := PackedByteArray()
	for sound: StringName in Catalog.SOUNDS:
		for wav: AudioStreamWAV in sounds[sound]:
			var data := wav.data
			var at := out.size()
			out.resize(at + 4)
			out.encode_u32(at, data.size())
			out.append_array(data)
	return out


static func _unpack(data: PackedByteArray) -> Dictionary:
	var out := {}
	var at := 0
	for sound: StringName in Catalog.SOUNDS:
		out[sound] = []
		for take: int in Catalog.SOUNDS[sound].takes:
			if at + 4 > data.size():
				return {}
			var size := data.decode_u32(at)
			if at + 4 + size > data.size():
				return {}
			out[sound].append(Dsp.wav(data.slice(at + 4, at + 4 + size), false))
			at += 4 + size
	return out if at == data.size() else {}


# ---- Files -------------------------------------------------------------------------------
static func _path(what: StringName) -> String:
	var source: Variant = SCORES[what] if SCORES.has(what) else Catalog.SOUNDS
	return "%s/%s-%d-%08x.pcm" % [FOLDER, what, VERSION, hash(var_to_str(source))]


# Written whole under another name first, so that a file cut short is never taken for a good one.
func _store(path: String, data: PackedByteArray) -> void:
	_queue.append(func() -> Callable:
		var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
		if f != null:
			f.store_buffer(data)
			f.close()
			DirAccess.rename_absolute(path + ".tmp", path)
		return func() -> void: pass)


# Removes what earlier versions left in our own folder.
func _sweep() -> void:
	var wanted := [_path(&"sounds").get_file()]
	for track: StringName in SCORES:
		wanted.append(_path(track).get_file())
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".pcm") and not file in wanted:
			DirAccess.remove_absolute(FOLDER.path_join(file))
