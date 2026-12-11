extends SceneTree

var checks := 0
var failures := 0
var capture_bus: AudioEffectCapture
var music_bus := 0
var sfx_bus := 0
var audio: Node
func _initialize() -> void: call_deferred("run")
func check(ok: bool,text: String) -> void:
	checks += 1
	print("AUDIO: ",text," -> ",ok)
	if not ok:
		failures += 1
		push_error("AUDIO FAIL: "+text)
func wait(seconds: float) -> void: await create_timer(seconds,true).timeout
func rms(effect: AudioEffectCapture) -> float:
	var samples := effect.get_buffer(effect.get_frames_available())
	var energy := 0.0
	for sample in samples: energy += sample.length_squared()*0.5
	return sqrt(energy/maxi(1,samples.size()))
func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	audio = root.get_node("AudioDirector")
	var settings := root.get_node("Preferences")
	var original: Dictionary = settings.values.duplicate(true)
	settings.values = settings.DEFAULTS.duplicate(true)
	settings.apply()
	music_bus = AudioServer.get_bus_index("Music")
	sfx_bus = AudioServer.get_bus_index("SFX")
	capture_bus = AudioEffectCapture.new()
	capture_bus.buffer_length = 2.0
	AudioServer.add_bus_effect(music_bus,capture_bus)
	var sfx_capture := AudioEffectCapture.new()
	sfx_capture.buffer_length = 2.0
	AudioServer.add_bus_effect(sfx_bus,sfx_capture)
	var master_capture := AudioEffectCapture.new()
	master_capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0,master_capture)
	for track in ["menu","village","wilderness","combat","boss"]:
		audio.request(track)
		await wait(1.8)
		capture_bus.clear_buffer()
		await wait(0.7)
		var level := rms(capture_bus)
		check(level>0.001 and level<0.5,"nonzero unclipped Music bus PCM: %s RMS %.5f" % [track,level])
		var playing := 0
		for voice in audio.music:
			if voice.playing: playing += 1
		check(playing==1,"crossfade settles to one loop: "+track)
	# Seek to the end, then cross the actual stream boundary.
	var voice: AudioStreamPlayer = audio.music[audio.active]
	voice.seek(voice.stream.get_length()-0.2)
	await wait(0.5)
	check(voice.playing and voice.get_playback_position()<2.0,"music crosses loop boundary without stopping")
	audio.victory()
	await wait(0.5)
	check(audio.cue.playing and rms(capture_bus)>0.001,"victory cue reaches Music bus")
	await wait(4.3)
	check(audio.victory_remaining<=0 and audio.current==audio.desired,"victory resumes desired soundtrack")
	sfx_capture.clear_buffer()
	audio.play_sfx(audio,"ui_confirm")
	await wait(0.15)
	check(rms(sfx_capture)>0.001,"UI SFX reaches SFX bus")
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	root.grab_focus()
	await wait(0.5)
	game.set_paused(false)
	sfx_capture.clear_buffer()
	audio.play_sfx(game.player,"heavy")
	await wait(0.3)
	check(rms(sfx_capture)>0.001,"spatial player SFX reaches native mixer")
	for i in 50: audio.play_sfx(audio,"heavy")
	check(get_nodes_in_group("combat_sounds").size()<=16,"SFX pool remains bounded under burst")
	await wait(2)
	check(get_nodes_in_group("combat_sounds").is_empty(),"SFX voices release after playback")
	AudioServer.set_bus_mute(sfx_bus,true)
	AudioServer.set_bus_mute(music_bus,true)
	await wait(0.3)
	master_capture.clear_buffer()
	await wait(0.3)
	check(rms(master_capture)<0.00001,"Music and SFX mute produce silent master output")
	AudioServer.set_bus_mute(music_bus,false)
	await wait(0.3)
	master_capture.clear_buffer()
	await wait(0.4)
	check(rms(master_capture)>0.0001,"unmuting Music restores actual mixed samples")
	AudioServer.set_bus_mute(0,true)
	check(AudioServer.is_bus_mute(0),"master mute controls output bus")
	AudioServer.set_bus_mute(0,false)
	AudioServer.remove_bus_effect(music_bus,0)
	AudioServer.remove_bus_effect(sfx_bus,0)
	AudioServer.remove_bus_effect(0,0)
	settings.values = original
	settings.apply()
	print("NATIVE_AUDIO_RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
