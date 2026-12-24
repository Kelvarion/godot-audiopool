extends Control

const SOUNDS := {
	"ClickButton": preload("res://demo/sfx/click.wav"),
	"CoinButton": preload("res://demo/sfx/coin.wav"),
	"HitButton": preload("res://demo/sfx/hit.wav"),
	"JumpButton": preload("res://demo/sfx/jump.wav"),
	"PowerupButton": preload("res://demo/sfx/powerup.wav"),
}


func _ready() -> void:
	for node_name in SOUNDS:
		var button: Button = get_node("%" + node_name)
		button.pressed.connect(func() -> void: AudioPool.play(SOUNDS[node_name], 0.0, 1.0, 0.08))
	%RapidButton.pressed.connect(_rapid_fire)
	%StopButton.pressed.connect(AudioPool.stop_all)
	_bind_slider(%MasterSlider, &"Master")
	_bind_slider(%MusicSlider, &"Music")
	_bind_slider(%SfxSlider, &"SFX")
	%VoiceMeter.max_value = AudioPool.voice_count
	_add_full_kit_note()


func _bind_slider(slider: HSlider, bus: StringName) -> void:
	slider.value = AudioPool.get_bus_volume(bus)
	slider.value_changed.connect(func(value: float) -> void: AudioPool.set_bus_volume(bus, value))


func _rapid_fire() -> void:
	# 30 requests in 30 frames: the retrigger gap and per-sound cap thin them out.
	var played := 0
	for index in 30:
		if AudioPool.play(SOUNDS["CoinButton"], 0.0, 1.0, 0.15) != null:
			played += 1
		await get_tree().process_frame
	%ResultLabel.text = "30 requests, %d voices started, nothing stacked into a blast." % played


func _process(_delta: float) -> void:
	%VoiceMeter.value = AudioPool.active_voices()
	%VoiceLabel.text = "Active voices: %d / %d" % [AudioPool.active_voices(), AudioPool.voice_count]


func _add_full_kit_note() -> void:
	var note := Label.new()
	note.text = "The full kit adds SaveManager, GridInventory and JuiceManager, plus the tests."
	note.add_theme_font_size_override("font_size", 14)
	note.modulate = Color("8c9bc2")
	add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	note.position += Vector2(24, -16)
