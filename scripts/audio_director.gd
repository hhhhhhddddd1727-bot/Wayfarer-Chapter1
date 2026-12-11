extends Node
# Two reusable music voices; a single victory cue; bounded spatial/UI SFX.
const TRACKS := ["menu","village","wilderness","combat","boss","victory"]
var streams: Dictionary = {}
var music: Array[AudioStreamPlayer] = []
var cue: AudioStreamPlayer
var current := ""
var desired := ""
var active := 0
var fade: Tween
var victory_remaining := 0.0
var encounter_hold := 0.0
var bird_clock := 12.0
var diagnostics := false
var diagnostic_clock := 0.0
var scene_mode := "menu"
var muted_for_tests := false
var event_count: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	diagnostics = "--verify-audio" in OS.get_cmdline_user_args()
	for track in TRACKS:
		var stream := load("res://assets/audio/"+track+".wav") as AudioStreamWAV
		if track!="victory":
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		streams[track] = stream
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Music"
		voice.volume_db = -70
		add_child(voice)
		music.append(voice)
	cue = AudioStreamPlayer.new()
	cue.bus = "Music"
	cue.volume_db = -12
	cue.stream = streams.victory
	add_child(cue)
	# Preload effects before combat, not on each hit.
	# Imported resource directory entries differ in exported PCKs. A content
	# manifest gives the editor and Windows release identical asset identities.
	var effects: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio_effects.json"))
	for key: String in effects:
		streams[key] = load("res://assets/audio/"+key+".wav")

func audible() -> bool:
	return DisplayServer.get_name()!="headless" and not muted_for_tests

func begin_cinematic() -> void:
	scene_mode = "cinematic"
	encounter_hold = 0
	victory_remaining = 0
	if fade and fade.is_valid(): fade.kill()
	for voice in music: voice.stop()
	cue.stop()
	for voice in get_tree().get_nodes_in_group("combat_sounds"): voice.queue_free()
	current = ""
	desired = ""

func request(track: String) -> void:
	if not track in TRACKS or track=="victory": return
	desired = track
	if victory_remaining>0 or current==track: return
	current = track
	if fade and fade.is_valid(): fade.kill()
	var old := music[active]
	active = 1-active
	var next := music[active]
	next.stop()
	next.stream = streams[track]
	next.volume_db = -65
	if audible(): next.play()
	fade = create_tween().set_parallel(true)
	fade.tween_property(old,"volume_db",-65.0,1.5)
	fade.tween_property(next,"volume_db",-16.0,1.5)
	fade.chain().tween_callback(old.stop)

func victory() -> void:
	victory_remaining = float(streams.victory.get_length())
	if audible(): cue.play()
	for voice in music: voice.volume_db = -30

func world_update(game: Node, delta: float) -> void:
	scene_mode = "world"
	var boss_fight := false
	var fighting := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.dead and enemy.state in ["pursuit","windup","active","recover","stagger"] and enemy.global_position.distance_to(game.player.global_position)<14:
			fighting = true
			boss_fight = boss_fight or enemy.enemy_type=="warden"
	if fighting: encounter_hold = 2.5
	else: encounter_hold = maxf(0,encounter_hold-delta)
	request("boss" if boss_fight else "combat" if encounter_hold>0 else "wilderness" if game.player.position.z < -24 else "village")

func _process(delta: float) -> void:
	if diagnostics:
		diagnostic_clock -= delta
		if diagnostic_clock<=0:
			diagnostic_clock = 2.0
			print("AUDIO_OUTPUT track=%s music_db=%.2f sfx_db=%.2f" % [current,AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Music"),0),AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("SFX"),0)])
	if victory_remaining>0:
		victory_remaining -= delta
		if victory_remaining<=0:
			current = ""
			request(desired)
	if get_tree().paused: return
	bird_clock -= delta
	if scene_mode=="world" and bird_clock<=0:
		bird_clock = randf_range(19,37)
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p: play_sfx(p,"bird",p.global_position+Vector3(randf_range(-14,14),5,randf_range(-14,14)))

func play_sfx(source: Node, kind: String, at: Vector3 = Vector3.INF) -> void:
	event_count[kind] = int(event_count.get(kind,0))+1
	if not audible() or not streams.has(kind) or get_tree().get_nodes_in_group("combat_sounds").size()>=16: return
	var spatial := source is Node3D or at!=Vector3.INF
	var voice: Node = AudioStreamPlayer3D.new() if spatial else AudioStreamPlayer.new()
	add_child(voice)
	voice.add_to_group("combat_sounds")
	voice.bus = "SFX"
	voice.stream = streams[kind]
	if source.has_method("enemy_voice_pitch"): voice.pitch_scale = source.enemy_voice_pitch(kind)
	voice.volume_db = -10 if kind in ["boss_slam","heavy"] else -18 if kind.begins_with("step") or kind=="footstep" else -12
	voice.process_mode = Node.PROCESS_MODE_PAUSABLE if spatial else Node.PROCESS_MODE_ALWAYS
	if spatial:
		voice.global_position = source.global_position if at==Vector3.INF else at
		voice.max_distance = 32
		voice.unit_size = 5
	voice.finished.connect(voice.queue_free)
	voice.play()

func build_ambience(world: Node3D) -> void:
	for pair in [[Vector3(0,3,-30),"wind"],[Vector3(-5,1,-9),"water"]]:
		var voice := AudioStreamPlayer3D.new()
		world.add_child(voice)
		voice.position = pair[0]
		voice.bus = "SFX"
		var stream := streams[pair[1]].duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		voice.stream = stream
		voice.volume_db = -18
		voice.max_distance = 48 if pair[1]=="wind" else 8
		voice.unit_size = 6 if pair[1]=="wind" else 2
		if audible(): voice.play()
