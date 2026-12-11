extends "res://scripts/enemy.gd"

const PATTERNS := [
	{"name":"WIDE SWEEP — dodge through", "startup":0.95,"active":0.22,"recovery":1.65,"range":3.1,"damage":23,"poise":28,"sound":"boss_sweep"},
	{"name":"BELL SLAM — move away", "startup":1.35,"active":0.3,"recovery":2.1,"range":3.8,"damage":35,"poise":60,"sound":"boss_slam"},
	{"name":"PIERCING THRUST — sidestep", "startup":0.8,"active":0.25,"recovery":1.6,"range":4.4,"damage":27,"poise":36,"sound":"boss_thrust"}
]
var pattern := 0

func _ready() -> void:
	enemy_type = "warden"
	persistent_id = "warden"
	max_health = 320
	super._ready()
	combat_config.poise_max = 100
	combat_config.stagger_duration = 1.25
	health_label.position.y = 3.4
	target_marker.position.y = 2.5

func begin_attack(_heavy: bool = false) -> void:
	pattern = attack_index%3
	attack_kind = "heavy" if pattern==1 else "basic"
	attack_data = PATTERNS[pattern]
	state = "windup"
	state_clock = float(attack_data.startup)
	attack_forward = (player.global_position-global_position)*Vector3(1,0,1)
	attack_forward = attack_forward.normalized()
	strike_done = false
	get_node("/root/AudioDirector").play_sfx(self,attack_data.sound)
	update_label()

func clear_strike() -> bool:
	var offset := (player.global_position-global_position)*Vector3(1,0,1)
	return line_of_sight() and (pattern==1 or offset.normalized().dot(attack_forward)>(0.88 if pattern==2 else -0.15))

func update_label() -> void:
	super.update_label()
	health_label.text = tr(PATTERNS[pattern].name)
	telegraph.scale = Vector3.ONE*(3.8 if pattern==1 else 2.2)
