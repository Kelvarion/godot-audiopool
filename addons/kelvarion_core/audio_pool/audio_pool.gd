## Pooled, polyphonic sound effects with pitch variance, anti-stacking and
## saved bus volumes.
##
## Autoload this script as "AudioPool" (the plugin does it for you).
##
##     AudioPool.play(coin_sound, 0.0, 1.0, 0.08)    # volume_db, pitch, +/-8%
##     AudioPool.play_at(hit_sound, enemy.global_position)
##     AudioPool.set_bus_volume(&"Music", 0.6)       # remembered next launch
extends Node

## Total simultaneous non-positional voices.
var voice_count: int = 16
var positional_voice_count: int = 8
var sfx_bus: StringName = &"SFX"
var music_bus: StringName = &"Music"
## Same sound playing at once, at most. Extra plays restart the oldest one.
var max_per_stream: int = 4
## Ignore the same sound re-triggered faster than this (stops 20 coins
## stacking into one loud, clipped blast).
var min_retrigger_msec: int = 30
## Put a hard limiter on the SFX bus so stacked effects cannot clip it.
var use_limiter: bool = true
var settings_path: String = "user://kelvarion_audio.cfg"

var _voices: Array[Node] = []
var _positional: Array[Node] = []
var _info: Dictionary = {}
var _last_play: Dictionary = {}
var _serial: int = 0
var _saved_buses: Dictionary = {}
var _save_due_msec: int = 0


func _ready() -> void:
	# UI sounds must still play from a pause menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(music_bus)
	_ensure_bus(sfx_bus)
	if use_limiter:
		_add_limiter(sfx_bus)
	for index in voice_count:
		_voices.append(_make_voice(AudioStreamPlayer.new()))
	for index in positional_voice_count:
		_positional.append(_make_voice(AudioStreamPlayer2D.new()))
	load_settings()


func _process(_delta: float) -> void:
	if _save_due_msec > 0 and Time.get_ticks_msec() >= _save_due_msec:
		save_settings()


func _exit_tree() -> void:
	if _save_due_msec > 0:
		save_settings()


## Plays a sound. Returns the player used, or null if it was skipped.
## Higher [param priority] sounds may steal voices from lower ones.
func play(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, pitch_variance: float = 0.0, priority: int = 0) -> AudioStreamPlayer:
	var player := _acquire(_voices, stream, priority) as AudioStreamPlayer
	if player != null:
		_start(player, stream, volume_db, pitch, pitch_variance, priority)
	return player


## Positional 2D version of play().
func play_at(stream: AudioStream, position: Vector2, volume_db: float = 0.0, pitch: float = 1.0, pitch_variance: float = 0.0, priority: int = 0) -> AudioStreamPlayer2D:
	var player := _acquire(_positional, stream, priority) as AudioStreamPlayer2D
	if player != null:
		player.global_position = position
		_start(player, stream, volume_db, pitch, pitch_variance, priority)
	return player


func stop_all() -> void:
	for player in _voices + _positional:
		player.call("stop")
	_last_play.clear()


func active_voices() -> int:
	var total := 0
	for player in _voices + _positional:
		if player.get("playing"):
			total += 1
	return total


## Volume as a 0..1 slider value. The change is saved shortly afterwards.
func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		push_warning("AudioPool: no audio bus named '%s'." % bus)
		return
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(value) if value > 0.0001 else -80.0)
	_remember(bus)


func get_bus_volume(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return 0.0
	var db := AudioServer.get_bus_volume_db(index)
	return 0.0 if db <= -79.9 else db_to_linear(db)


func set_bus_muted(bus: StringName, muted: bool) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_mute(index, muted)
		_remember(bus)


func is_bus_muted(bus: StringName) -> bool:
	var index := AudioServer.get_bus_index(bus)
	return index >= 0 and AudioServer.is_bus_mute(index)


func save_settings() -> Error:
	_save_due_msec = 0
	var config := ConfigFile.new()
	for bus in _saved_buses:
		config.set_value("volume", String(bus), get_bus_volume(bus))
		config.set_value("mute", String(bus), is_bus_muted(bus))
	return config.save(settings_path)


## Applies saved volumes. Buses the player never changed keep your defaults.
func load_settings() -> void:
	var config := ConfigFile.new()
	if not FileAccess.file_exists(settings_path) or config.load(settings_path) != OK:
		return
	if not config.has_section("volume"):
		return
	for bus_name in config.get_section_keys("volume"):
		var bus := StringName(bus_name)
		if AudioServer.get_bus_index(bus) < 0:
			continue
		set_bus_volume(bus, float(config.get_value("volume", bus_name, 1.0)))
		set_bus_muted(bus, bool(config.get_value("mute", bus_name, false)))
	_save_due_msec = 0


# --- internals -------------------------------------------------------------

func _remember(bus: StringName) -> void:
	_saved_buses[bus] = true
	_save_due_msec = Time.get_ticks_msec() + 400


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")


func _add_limiter(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if not ClassDB.class_exists("AudioEffectHardLimiter"):
		return
	for effect_index in AudioServer.get_bus_effect_count(index):
		if AudioServer.get_bus_effect(index, effect_index).is_class("AudioEffectHardLimiter"):
			return
	var limiter: AudioEffect = ClassDB.instantiate("AudioEffectHardLimiter")
	limiter.set("ceiling_db", -0.3)
	AudioServer.add_bus_effect(index, limiter)


func _make_voice(player: Node) -> Node:
	player.set("bus", sfx_bus)
	add_child(player)
	_info[player] = {"priority": 0, "serial": 0}
	return player


func _acquire(pool: Array[Node], stream: AudioStream, priority: int) -> Node:
	if stream == null:
		return null
	var key := stream.get_instance_id()
	var now := Time.get_ticks_msec()
	if _last_play.has(key) and now - _last_play[key] < min_retrigger_msec:
		return null
	var free: Node = null
	var same: Array[Node] = []
	var victim: Node = null
	for player in pool:
		if not player.get("playing"):
			if free == null:
				free = player
			continue
		if player.get("stream") == stream:
			same.append(player)
		var info: Dictionary = _info[player]
		if info["priority"] <= priority and (victim == null or _is_weaker(info, _info[victim])):
			victim = player
	var chosen: Node = null
	if max_per_stream > 0 and same.size() >= max_per_stream:
		chosen = same[0]
		for player in same:
			if _info[player]["serial"] < _info[chosen]["serial"]:
				chosen = player
		if _info[chosen]["priority"] > priority:
			return null
	else:
		chosen = free if free != null else victim
	if chosen != null:
		_last_play[key] = now
	return chosen


func _is_weaker(a: Dictionary, b: Dictionary) -> bool:
	if a["priority"] != b["priority"]:
		return a["priority"] < b["priority"]
	return a["serial"] < b["serial"]


func _start(player: Node, stream: AudioStream, volume_db: float, pitch: float, pitch_variance: float, priority: int) -> void:
	_serial += 1
	_info[player] = {"priority": priority, "serial": _serial}
	player.set("stream", stream)
	player.set("volume_db", volume_db)
	var variance := clampf(pitch_variance, 0.0, 0.9)
	player.set("pitch_scale", maxf(0.01, pitch * randf_range(1.0 - variance, 1.0 + variance)))
	player.call("play")
