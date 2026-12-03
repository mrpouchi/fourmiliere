class_name Sound
extends Node
## Chiptune sound effects synthesised at start-up, and music tracks from assets/audio/music
## (the ambient tracks of Fièvre 21, by the same author).
## Example: [code]sound.play("spit")[/code]; [code]sound.music("boss")[/code].

const RATE := 22050
## Each voice: [wave, freq, dur, vol, delay, slide_to]; wave "noise" uses freq as a low-pass cutoff.
const SFX := {
	"spit": [["triangle", 760.0, 0.05, 0.05, 0.0, 420.0]],
	"hit": [["noise", 2600.0, 0.04, 0.12, 0.0, 0.0]],
	"kill": [["noise", 900.0, 0.12, 0.22, 0.0, 0.0], ["square", 180.0, 0.12, 0.08, 0.0, 70.0]],
	"door": [["noise", 3500.0, 0.03, 0.3, 0.0, 0.0], ["square", 260.0, 0.07, 0.12, 0.05, 0.0], ["square", 390.0, 0.09, 0.1, 0.11, 0.0]],
	"hurt": [["saw", 170.0, 0.28, 0.22, 0.0, 55.0]],
	"dash": [["noise", 1400.0, 0.13, 0.16, 0.0, 0.0]],
	"pickup": [["square", 1100.0, 0.05, 0.06, 0.0, 0.0], ["square", 1500.0, 0.07, 0.06, 0.05, 0.0]],
	"item": [["square", 523.0, 0.16, 0.09, 0.0, 0.0], ["square", 659.0, 0.16, 0.09, 0.09, 0.0], ["square", 784.0, 0.16, 0.09, 0.18, 0.0], ["square", 1047.0, 0.16, 0.09, 0.27, 0.0]],
	"unlock": [["triangle", 784.0, 0.14, 0.1, 0.4, 0.0], ["triangle", 988.0, 0.14, 0.1, 0.48, 0.0], ["triangle", 1175.0, 0.14, 0.1, 0.56, 0.0]],
	"hatch": [["square", 520.0, 0.05, 0.08, 0.0, 0.0], ["square", 780.0, 0.06, 0.07, 0.04, 0.0]],
	"lay": [["triangle", 300.0, 0.15, 0.12, 0.0, 520.0]],
	"boom": [["noise", 600.0, 0.4, 0.4, 0.0, 0.0], ["saw", 90.0, 0.3, 0.15, 0.0, 40.0]],
	"slam": [["noise", 420.0, 0.25, 0.3, 0.0, 0.0], ["square", 70.0, 0.2, 0.12, 0.0, 40.0]],
	"glue": [["sine", 240.0, 0.08, 0.08, 0.0, 160.0]],
	"boss": [["saw", 80.0, 0.9, 0.22, 0.0, 45.0], ["square", 120.0, 0.9, 0.08, 0.1, 60.0]],
	"buy": [["square", 880.0, 0.06, 0.08, 0.0, 0.0], ["square", 1320.0, 0.1, 0.08, 0.06, 0.0]],
	"denied": [["square", 140.0, 0.12, 0.1, 0.0, 0.0]],
	"heal": [["sine", 660.0, 0.08, 0.1, 0.0, 0.0], ["sine", 990.0, 0.12, 0.1, 0.07, 0.0]],
	"target": [["square", 1400.0, 0.03, 0.05, 0.0, 0.0]],
	"fall": [["triangle", 600.0, 0.6, 0.15, 0.0, 80.0]],
	"wall": [["noise", 1200.0, 0.08, 0.2, 0.0, 0.0]],
	"die": [["square", 392.0, 0.25, 0.1, 0.0, 0.0], ["square", 330.0, 0.25, 0.1, 0.18, 0.0], ["square", 262.0, 0.25, 0.1, 0.36, 0.0], ["square", 196.0, 0.25, 0.1, 0.54, 0.0]],
	"win": [["square", 523.0, 0.2, 0.1, 0.0, 0.0], ["square", 659.0, 0.2, 0.1, 0.12, 0.0], ["square", 784.0, 0.2, 0.1, 0.24, 0.0], ["square", 1047.0, 0.2, 0.1, 0.36, 0.0], ["square", 1319.0, 0.2, 0.1, 0.48, 0.0]],
}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
## Music mode -> track file in assets/audio/music.
const TRACKS := {"menu": "main", "explore": "arcana", "shop": "shop", "boss": "boss", "win": "celestial"}
const FADE := 0.8  # seconds for a full cross-fade
var _tracks := {}  # mode -> AudioStreamPlayer, created on first use
var _mode := ""
var _last_hit := 0.0


func _ready() -> void:
	for name in SFX:
		_streams[name] = _render(SFX[name], _length(SFX[name]))
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


## Plays the named effect on the next free voice.
func play(name: String) -> void:
	if not _streams.has(name):
		return
	if name == "hit":
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_hit < 0.05:
			return
		_last_hit = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	# small random pitch on frequent sounds so repeats don't sound mechanical
	p.pitch_scale = randf_range(1.0 - Cfg.v("sfx_pitch_jitter"), 1.0 + Cfg.v("sfx_pitch_jitter")) if name in ["spit", "hit", "kill", "hatch", "pickup"] else 1.0
	p.play()


## Cross-fades to the music of [param mode] (a key of [constant TRACKS]). Each track resumes
## where it was paused, so moving between rooms does not restart it.
func music(mode: String) -> void:
	if mode == _mode or not TRACKS.has(mode):
		return
	_mode = mode
	if not _tracks.has(mode):
		var stream: AudioStreamMP3 = load("res://assets/audio/music/%s.mp3" % TRACKS[mode])
		if stream == null:
			return
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = -80.0
		add_child(p)
		p.play()
		_tracks[mode] = p
	_tracks[mode].stream_paused = false


func _process(dt: float) -> void:
	var full: float = Cfg.v("music_volume")
	for mode in _tracks:
		var p: AudioStreamPlayer = _tracks[mode]
		if p.stream_paused:
			continue
		var v := db_to_linear(p.volume_db)
		v = move_toward(v, full if mode == _mode else 0.0, full * dt / FADE)
		p.volume_db = linear_to_db(maxf(v, 0.0001))
		if mode != _mode and v <= 0.0001:
			p.stream_paused = true


func _length(voices: Array) -> float:
	var l := 0.0
	for v in voices:
		l = maxf(l, v[4] + v[2])
	return l + 0.02


func _render(voices: Array, length: float, buf: PackedFloat32Array = PackedFloat32Array()) -> AudioStreamWAV:
	var n := int(length * RATE)
	if buf.is_empty():
		buf.resize(n)
	for v in voices:
		_add_voice(buf, v)
	return _to_wav(buf)


func _add_voice(buf: PackedFloat32Array, v: Array) -> void:
	var wave: String = v[0]
	var f0: float = v[1]
	var dur: float = v[2]
	var vol: float = v[3]
	var start := int(v[4] * RATE)
	var slide: float = v[5]
	var n := int(dur * RATE)
	var phase := 0.0
	var lp := 0.0
	var seed := 12345
	var alpha := clampf(f0 / RATE * 2.0 * PI, 0.0, 1.0)
	for i in n:
		var k := start + i
		if k >= buf.size():
			break
		var tt := float(i) / n
		var env := vol * pow(0.001, tt)  # exponential decay to silence
		var s := 0.0
		if wave == "noise":
			seed = (seed * 16807) % 2147483647
			var white := float(seed) / 2147483647.0 * 2.0 - 1.0
			lp += alpha * (white - lp)
			s = lp * 2.0
		else:
			var f := f0 * pow(slide / f0, tt) if slide > 0.0 else f0
			phase = fmod(phase + f / RATE, 1.0)
			match wave:
				"square":
					s = 1.0 if phase < 0.5 else -1.0
				"triangle":
					s = 4.0 * absf(phase - 0.5) - 1.0
				"saw":
					s = phase * 2.0 - 1.0
				_:
					s = sin(phase * TAU)
		buf[k] += s * env


func _to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
