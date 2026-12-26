# AGENTS.md: Kelvarion AudioPool (free Lite of Kelvarion Core Systems) for Godot 4

For coding assistants. Everything below is taken from the kit's own source files in `addons/kelvarion_core/`. If this file and the source disagree, the source is right.

Tested on: Godot 4.3, 4.7.2 and 4.8 (standard build, Windows). Not tested: .NET, web, mobile, Godot 3.
Plain GDScript: no dependencies. Enable the plugin once (Project Settings > Plugins) so the autoloads are registered.

## Rules that cause most mistakes
- `AudioPool` is an autoload (the plugin registers it when you enable it in Project Settings > Plugins). Call it by name. Do not `.new()` it and do not add it as a scene node.
- `AudioPool.play(stream, volume_db, pitch, pitch_variance)` returns the player; the same stream re-triggered within `min_retrigger_msec` is ignored on purpose.
- Bus volumes are LINEAR (0.0 to 1.0) in `set_bus_volume`, and are remembered between launches in `settings_path`.
- The Lite is AudioPool only. `SaveManager`, `JuiceManager`, `GridInventory`, `ItemDef` and `ItemDatabase` are in the full kit: do not write code that uses them in a project that has the Lite alone.

## Wiring recipes (complete, each was run headless)

### 1. Play a sound with pitch variance, at a position, and set a volume
```gdscript
extends Node2D

@export var coin_sound: AudioStream


func _ready() -> void:
	AudioPool.play(coin_sound, 0.0, 1.0, 0.08)           # volume_db, pitch, +/-8% variance
	AudioPool.play_at(coin_sound, global_position)       # positional (AudioStreamPlayer2D)
	AudioPool.set_bus_volume(&"Music", 0.6)              # linear 0..1, remembered next launch
```

## Godot 3 idioms: do not use them
This is Godot 4 GDScript 2.0. Write the Godot 4 form:
- `@export var x: float = 1.0`, not `export var x = 1.0`; `@onready var n = $Child`, not `onready var`.
- `signal.connect(callable)` and `signal.emit(args)`, not `connect("signal", self, "method")` or `emit_signal(...)`.
- `await get_tree().process_frame`, not `yield(...)`. `PackedScene.instantiate()`, not `instance()`.
- `StringName` literals such as `&"coin"`. `Callable`, not `FuncRef`. `FileAccess.open(...)`, not `File.new()`.

## Run it
The Lite has no test suite. Open `project.godot` and press F5 for the demo, or run headless: `godot --headless --path . --import` once, then your own scene.

## API (from the source)

### AudioPool  (extends Node, `kelvarion_core/audio_pool/audio_pool.gd`)
Pooled, polyphonic sound effects with pitch variance, anti-stacking and saved bus volumes. Autoload this script as "AudioPool" (the plugin does it for you).
```gdscript
AudioPool.play(coin_sound, 0.0, 1.0, 0.08)    # volume_db, pitch, +/-8%
AudioPool.play_at(hit_sound, enemy.global_position)
AudioPool.set_bus_volume(&"Music", 0.6)       # remembered next launch
```

Public variables:
```gdscript
## Total simultaneous non-positional voices.
var voice_count: int = 16
var positional_voice_count: int = 8
var sfx_bus: StringName = &"SFX"
var music_bus: StringName = &"Music"
## Same sound playing at once, at most. Extra plays restart the oldest one.
var max_per_stream: int = 4
## Ignore the same sound re-triggered faster than this (stops 20 coins stacking into one loud, clipped blast).
var min_retrigger_msec: int = 30
## Put a hard limiter on the SFX bus so stacked effects cannot clip it.
var use_limiter: bool = true
var settings_path: String = "user://kelvarion_audio.cfg"
```
Methods (`_init` is the constructor):
```gdscript
## Plays a sound. Returns the player used, or null if it was skipped. Higher [param priority] sounds may steal voices from lower ones.
func play(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, pitch_variance: float = 0.0, priority: int = 0) -> AudioStreamPlayer
## Positional 2D version of play().
func play_at(stream: AudioStream, position: Vector2, volume_db: float = 0.0, pitch: float = 1.0, pitch_variance: float = 0.0, priority: int = 0) -> AudioStreamPlayer2D
func stop_all() -> void
func active_voices() -> int
## Volume as a 0..1 slider value. The change is saved shortly afterwards.
func set_bus_volume(bus: StringName, linear: float) -> void
func get_bus_volume(bus: StringName) -> float
func set_bus_muted(bus: StringName, muted: bool) -> void
func is_bus_muted(bus: StringName) -> bool
func save_settings() -> Error
## Applies saved volumes. Buses the player never changed keep your defaults.
func load_settings() -> void
```

License: MIT, see LICENSE.txt in this folder.
