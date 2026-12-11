extends RefCounted
class_name CombatAudio
static var clips: Dictionary = {}

static func play(parent: Node, kind: String) -> void:
	var director := parent.get_node_or_null("/root/AudioDirector")
	if director and director.streams.has(kind):
		director.play_sfx(parent,kind)
		return
	if DisplayServer.get_name()=="headless":
		return
	if parent.get_tree().get_nodes_in_group("combat_sounds").size()>=16:
		return
	if not clips.has(kind):
		var length := 0.25 if kind in ["heavy","death","stagger","enemy_heavy"] else 0.07 if kind=="footstep" else 0.14
		var count := int(length*22050)
		var data := PackedByteArray()
		data.resize(count*2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 71+kind.hash()
		var filtered := 0.0
		for i in count:
			var t := float(i)/22050
			var progress := float(i)/count
			filtered = lerpf(filtered,rng.randf_range(-1,1),0.28)
			var tone := 90.0 if kind in ["heavy","death","hurt","stagger"] else 180.0
			var envelope := sin(PI*progress)*exp(-progress*4)
			var sample := (filtered*0.8+sin(t*TAU*(tone*(1-progress*0.35)))*0.3)*envelope
			if kind in ["swing","dodge"]:
				sample = filtered*envelope
			data.encode_s16(i*2,int(sample*15000))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 22050
		stream.data = data
		clips[kind] = stream
	var sound := AudioStreamPlayer.new()
	parent.add_child(sound)
	sound.add_to_group("combat_sounds")
	sound.add_to_group("transient_effects")
	sound.process_mode = Node.PROCESS_MODE_PAUSABLE
	sound.volume_db = -19 if kind=="footstep" else -10 if kind in ["heavy","death"] else -14
	sound.bus = "SFX"
	sound.stream = clips[kind]
	sound.finished.connect(sound.queue_free)
	sound.play()
