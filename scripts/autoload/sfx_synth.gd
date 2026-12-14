extends Node

## SfxSynth Autoload
## Procedural 8-bit / 16-bit cute dark-fantasy sound synthesizer using AudioStreamGenerator.
## Produces crisp chiptune SFX for Tetris moves, escalating combo chimes, weapons,
## elemental synergies, Interrupt/Clutch cues, enemy interference, and prestige fanfare.

const MIX_RATE: float = 22050.0
const MAX_VOICES: int = 16

enum WaveType { SINE, SQUARE, TRIANGLE, SAW, NOISE }

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[Dictionary] = []
var _muted: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if DisplayServer.get_name() == "headless":
		return
	_player = AudioStreamPlayer.new()
	_player.name = "SynthPlayer"
	_player.bus = "Master"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.08
	_player.stream = gen
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	_voices.clear()
	_playback = null
	if _player != null:
		_player.stop()
		_player.stream = null


func set_muted(muted: bool) -> void:
	_muted = muted
	if muted:
		_voices.clear()


func is_muted() -> bool:
	return _muted


func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted


func _get_effective_volume() -> float:
	if _muted:
		return 0.0
	var master_vol: float = float(SaveManager.settings.get("master_volume", 0.85))
	var sfx_vol: float = float(SaveManager.settings.get("sfx_volume", 0.90))
	return clampf(master_vol * sfx_vol, 0.0, 1.0)


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames_avail: int = _playback.get_frames_available()
	if frames_avail <= 0:
		return

	var vol: float = _get_effective_volume()
	if vol <= 0.001 or _voices.is_empty():
		for _i in range(frames_avail):
			_playback.push_frame(Vector2.ZERO)
		return

	var dt: float = 1.0 / MIX_RATE
	for _i in range(frames_avail):
		var mix: float = 0.0
		for v_idx in range(_voices.size() - 1, -1, -1):
			var v: Dictionary = _voices[v_idx]
			if v["delay"] > 0.0:
				v["delay"] -= dt
				continue
			v["elapsed"] += dt
			var t: float = v["elapsed"]
			var dur: float = v["duration"]
			if t >= dur:
				_voices.remove_at(v_idx)
				continue

			var progress: float = t / dur
			var freq: float = lerpf(v["freq_start"], v["freq_end"], progress)
			v["phase"] = fmod(v["phase"] + freq * dt, 1.0)
			var raw: float = _sample_wave(v["wave"], v["phase"])

			# Fast attack + exponential decay envelope
			var attack: float = minf(1.0, t / 0.008)
			var decay: float = pow(1.0 - progress, float(v["decay_curve"]))
			mix += raw * v["amp"] * attack * decay

		var out: float = clampf(mix * vol, -0.85, 0.85)
		_playback.push_frame(Vector2(out, out))


func _sample_wave(wave: int, phase: float) -> float:
	match wave:
		WaveType.SINE:
			return sin(phase * TAU)
		WaveType.SQUARE:
			return 0.7 if phase < 0.5 else -0.7
		WaveType.TRIANGLE:
			return 4.0 * absf(phase - 0.5) - 1.0
		WaveType.SAW:
			return 2.0 * phase - 1.0
		WaveType.NOISE:
			return _rng.randf_range(-1.0, 1.0)
	return 0.0


func _add_voice(
	wave: int,
	freq_start: float,
	freq_end: float,
	duration: float,
	amp: float = 0.25,
	delay: float = 0.0,
	decay_curve: float = 1.6
) -> void:
	if _muted or _get_effective_volume() <= 0.001:
		return
	if _voices.size() >= MAX_VOICES:
		_voices.remove_at(0)
	_voices.append({
		"wave": wave,
		"freq_start": freq_start,
		"freq_end": freq_end,
		"duration": maxf(0.02, duration),
		"amp": amp,
		"delay": maxf(0.0, delay),
		"elapsed": 0.0,
		"phase": 0.0,
		"decay_curve": decay_curve
	})


# --- Tetris Board SFX ---

func play_move() -> void:
	_add_voice(WaveType.TRIANGLE, 320.0, 260.0, 0.045, 0.14)


func play_rotate() -> void:
	_add_voice(WaveType.SQUARE, 440.0, 620.0, 0.06, 0.12)


func play_soft_drop() -> void:
	_add_voice(WaveType.TRIANGLE, 210.0, 160.0, 0.035, 0.10)


func play_hard_drop() -> void:
	_add_voice(WaveType.SQUARE, 260.0, 75.0, 0.11, 0.24)
	_add_voice(WaveType.NOISE, 180.0, 80.0, 0.07, 0.14)


func play_hold() -> void:
	_add_voice(WaveType.TRIANGLE, 392.0, 523.25, 0.08, 0.18)


func play_line_clear(line_count: int, combo: int, is_t_spin: bool = false) -> void:
	var scale: Array[float] = [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]
	var base_idx: int = clampi(combo, 0, scale.size() - 3)
	var notes: int = clampi(line_count + (1 if is_t_spin else 0), 1, 5)
	for i in range(notes):
		var idx: int = clampi(base_idx + i, 0, scale.size() - 1)
		_add_voice(WaveType.SQUARE, scale[idx], scale[idx] * 1.02, 0.13, 0.18, float(i) * 0.045, 1.4)
	if line_count >= 4:
		_add_voice(WaveType.TRIANGLE, 1046.5, 1318.5, 0.25, 0.22, 0.14, 1.2)


# --- Weapon & Synergy SFX ---

func play_weapon_fire(piece_id: String) -> void:
	match piece_id:
		"I":
			_add_voice(WaveType.SAW, 1180.0, 340.0, 0.14, 0.16)
		"O":
			_add_voice(WaveType.NOISE, 220.0, 48.0, 0.22, 0.26, 0.0, 2.0)
			_add_voice(WaveType.SQUARE, 140.0, 52.0, 0.20, 0.22)
		"T":
			_add_voice(WaveType.TRIANGLE, 680.0, 960.0, 0.09, 0.16)
			_add_voice(WaveType.TRIANGLE, 840.0, 1180.0, 0.09, 0.14, 0.04)
		"L":
			_add_voice(WaveType.SAW, 360.0, 180.0, 0.14, 0.18)
			_add_voice(WaveType.NOISE, 400.0, 160.0, 0.12, 0.10)
		"J":
			_add_voice(WaveType.SINE, 920.0, 1280.0, 0.14, 0.16)
		"S":
			_add_voice(WaveType.SINE, 260.0, 480.0, 0.12, 0.16)
			_add_voice(WaveType.SINE, 340.0, 620.0, 0.10, 0.12, 0.05)
		"Z":
			_add_voice(WaveType.SQUARE, 1320.0, 420.0, 0.08, 0.15)
			_add_voice(WaveType.NOISE, 900.0, 320.0, 0.07, 0.10, 0.02)
		_:
			_add_voice(WaveType.TRIANGLE, 500.0, 700.0, 0.08, 0.15)


func play_synergy_burst(synergy_type: int) -> void:
	match synergy_type:
		GameData.SynergyType.PLASMA_EXPLOSION:
			_add_voice(WaveType.SAW, 240.0, 980.0, 0.20, 0.22)
			_add_voice(WaveType.NOISE, 520.0, 90.0, 0.24, 0.20, 0.06)
		GameData.SynergyType.FROZEN_FOREST:
			_add_voice(WaveType.SINE, 659.25, 987.77, 0.22, 0.20)
			_add_voice(WaveType.TRIANGLE, 523.25, 783.99, 0.24, 0.16, 0.06)
		GameData.SynergyType.WILDFIRE:
			_add_voice(WaveType.SAW, 300.0, 620.0, 0.20, 0.18)
			_add_voice(WaveType.NOISE, 600.0, 220.0, 0.22, 0.14, 0.03)
		GameData.SynergyType.SHATTER:
			_add_voice(WaveType.SQUARE, 1480.0, 520.0, 0.14, 0.22)
			_add_voice(WaveType.TRIANGLE, 1760.0, 880.0, 0.18, 0.18, 0.04)


# --- Combat Event Cues ---

func play_interrupt() -> void:
	_add_voice(WaveType.SQUARE, 587.33, 880.0, 0.10, 0.22)
	_add_voice(WaveType.SQUARE, 880.0, 1174.66, 0.16, 0.22, 0.07)


func play_clutch() -> void:
	_add_voice(WaveType.SQUARE, 523.25, 523.25, 0.08, 0.22)
	_add_voice(WaveType.SQUARE, 659.25, 659.25, 0.08, 0.22, 0.06)
	_add_voice(WaveType.SQUARE, 783.99, 1046.50, 0.22, 0.26, 0.12)


func play_enemy_action() -> void:
	_add_voice(WaveType.SAW, 210.0, 95.0, 0.20, 0.22)
	_add_voice(WaveType.SQUARE, 165.0, 82.0, 0.18, 0.18, 0.04)


func play_boss_phase() -> void:
	_add_voice(WaveType.SAW, 110.0, 220.0, 0.26, 0.24)
	_add_voice(WaveType.SAW, 164.81, 329.63, 0.28, 0.22, 0.10)
	_add_voice(WaveType.NOISE, 300.0, 90.0, 0.30, 0.16, 0.15)


func play_player_hurt() -> void:
	_add_voice(WaveType.SQUARE, 185.0, 68.0, 0.18, 0.26)
	_add_voice(WaveType.NOISE, 260.0, 110.0, 0.12, 0.16)


func play_upgrade_fanfare() -> void:
	var arp: Array[float] = [392.0, 493.88, 587.33, 783.99]
	for i in range(arp.size()):
		_add_voice(WaveType.TRIANGLE, arp[i], arp[i] * 1.03, 0.16, 0.22, float(i) * 0.06, 1.3)


func play_prestige_fanfare() -> void:
	var notes: Array[float] = [261.63, 329.63, 392.0, 523.25, 659.25, 783.99, 1046.50]
	for i in range(notes.size()):
		_add_voice(WaveType.SQUARE, notes[i], notes[i], 0.22, 0.18, float(i) * 0.075, 1.2)
		_add_voice(WaveType.TRIANGLE, notes[i] * 0.5, notes[i] * 0.5, 0.25, 0.16, float(i) * 0.075, 1.2)
