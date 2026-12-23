extends RefCounted
## Shared by the audio tools: renders a track or a sound without the game, writes WAV files, measures levels.

const Mixer := preload("res://src/audio/music/mixer.gd")
const Score := preload("res://src/audio/music/score.gd")
const Rack := preload("res://src/audio/synth/rack.gd")
const TRACKS := ["title", "floor1", "floor2", "floor3", "boss", "final", "shop", "over", "win"]


## The score of a track by name.
static func score(name: String) -> Dictionary:
	return load("res://src/audio/music/scores/%s.gd" % name).SCORE


## Renders a whole track on this thread; [param only] keeps one part (-1: all). Returns 16-bit stereo bytes.
static func render(s: Dictionary, samples: Dictionary, only := -1) -> PackedByteArray:
	var lists := Mixer.cut(s, 4)
	var pieces := []
	for k in 4:
		if only >= 0:
			lists[k] = lists[k].filter(func(n: Score.Note) -> bool: return n.part == only)
		for n: Score.Note in lists[k]:
			var key := Mixer.key_of(s, n)
			if not samples.has(key):
				samples[key] = Rack.render(key)
		pieces.append(Mixer.piece(s, lists[k], k, 4, samples))
	var out := PackedByteArray()
	for k in 4:
		out.append_array(Mixer.finish(s, pieces, k))
	return out


## Writes 16-bit samples as a WAV file.
static func save(path: String, data: PackedByteArray, channels: int, rate := 32000) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data.size())
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(channels)
	f.store_32(rate)
	f.store_32(rate * channels * 2)
	f.store_16(channels * 2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data.size())
	f.store_buffer(data)
	f.close()
