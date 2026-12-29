# AudioPool for Godot 4

Pooled sound playback in pure GDScript: priority-based voice stealing, per-sound caps, pitch variance,
a retrigger guard, a limiter on the SFX bus, and Music/SFX volumes saved between launches.

![The AudioPool demo scene](preview.png)

[Free download and full kit on itch.io](https://kelvarion.itch.io/godot-audiopool) | [Tutorial for the full kit](https://kelvarionworks.com/assets/docs/core-systems/tutorial/?utm_source=github)
The picture is the free demo in this repository.

If this saved you an hour, a quick star rating or 1-line comment on our itch.io page helps a tiny indie studio show up in search.
[Rate or comment on itch.io](https://kelvarion.itch.io/godot-audiopool)

Tested on Godot 4.3, 4.7.2 and 4.8 (standard build, Windows). Web, mobile and C# projects have not been tested.

## Try it

Open `project.godot` and press F5.

## Add it to your game

Copy `addons/kelvarion_core/` into your project, then enable **Kelvarion AudioPool** under
Project Settings > Plugins.

```gdscript
AudioPool.play(stream, volume_db, pitch, pitch_variance, priority)
AudioPool.play_at(stream, global_position)
AudioPool.set_bus_volume(&"Music", 0.6)  # 0..1, remembered
AudioPool.set_bus_muted(&"SFX", true)
AudioPool.stop_all()
```

## Tests and sounds

Checked by automated tests. The demo sounds are generated from code.

## License

[MIT](LICENSE).

## More

- Tutorial for the full kit: <https://kelvarionworks.com/assets/docs/core-systems/tutorial/>
- Documentation: <https://kelvarionworks.com/assets/docs/core-systems/>
- This sample on itch.io: <https://kelvarion.itch.io/godot-audiopool>
- Godot 4 Core Systems (separate paid kit, not in this repository; the current price is on its itch page): saves, inventory, camera juice and a sound pool. Buy on itch: <https://kelvarion.itch.io/godot-audiopool>
