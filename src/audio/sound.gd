class_name Sound
extends Node
## Chiptune sound effects and music, synthesised at start-up (no audio files).
## Example: [code]sound.play("spit")[/code]; [code]sound.music("fight")[/code].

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
var _music: AudioStreamPlayer
var _tracks := {}
var _mode := ""
var _last_hit := 0.0


func _ready() -> void:
	for name in SFX:
		_streams[name] = _render(SFX[name], _length(SFX[name]))
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	for mode in ["calm", "fight", "boss"]:
		_tracks[mode] = _render_music(mode)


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


## Switches the looping music to "calm", "fight" or "boss" (no-op when already playing it).
func music(mode: String) -> void:
	if mode == _mode:
		return
	_mode = mode
	_music.stream = _tracks[mode]
	_music.volume_db = linear_to_db(maxf(0.001, Cfg.v("music_volume")))
	_music.play()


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
	return _to_wav(buf, false)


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


func _render_music(mode: String) -> AudioStreamWAV:
	var bpm: float = {"calm": 84.0, "fight": 118.0, "boss": 132.0}[mode]
	var step := 60.0 / bpm / 2.0
	var steps := 64
	var buf := PackedFloat32Array()
	buf.resize(int(step * steps * RATE) + 1)
	var roots: Array = {"calm": [57, 53, 55, 52], "fight": [57, 57, 53, 55], "boss": [52, 53, 52, 51]}[mode]
	var arp: Array = [0, 3, 6, 3] if mode == "boss" else [0, 3, 7, 12]
	for st in steps:
		@warning_ignore("integer_division")
		var root: int = roots[(st / 16) % 4]
		var s16 := st % 16
		var at := st * step
		if s16 % 4 == 0:
			_add_voice(buf, ["triangle", _midi(root - 24), step * 3.5, 0.12, at, 0.0])
		if mode != "calm" or s16 % 2 == 0:
			_add_voice(buf, ["square", _midi(root + arp[s16 % 4]), step * 0.9, 0.03 if mode == "calm" else 0.04, at, 0.0])
		if mode != "calm" and s16 % 4 == 2:
			_add_voice(buf, ["noise", 6000.0, 0.03, 0.05, at, 0.0])
	return _to_wav(buf, true)


func _midi(m: int) -> float:
	return 440.0 * pow(2.0, (m - 69) / 12.0)


func _to_wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w
