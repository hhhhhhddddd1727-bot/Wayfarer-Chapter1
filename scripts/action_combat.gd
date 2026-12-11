extends RefCounted
class_name ActionCombat

var actor: CharacterBody3D
var tuning: CombatConfig
var state := "move"
var kind := ""
var elapsed := 0.0
var duration := 0.0
var combo := 0
var attack_data: Dictionary = {}
var hit_ids: Array[int] = []
var queued := ""
var queued_dodge_direction := Vector3.INF
var queue_ttl := 0.0
var regen_clock := 0.0
var poise_damage := 0.0
var poise_clock := 0.0
var hitstop := 0.0
var dodge_direction := Vector3.ZERO
var dry_feedback_clock := 0.0

func _init(player: CharacterBody3D, config: CombatConfig) -> void:
	actor = player
	tuning = config
func phase() -> String:
	if state=="attack":
		return "startup" if elapsed<float(attack_data.startup) else "active" if elapsed<float(attack_data.startup)+float(attack_data.active) else "recovery"
	if state=="dodge":
		return "startup" if elapsed<tuning.dodge_startup else "active" if elapsed<tuning.dodge_recovery else "recovery"
	return state
func invincible() -> bool:
	return state=="dodge" and elapsed>=tuning.dodge_startup and elapsed<tuning.dodge_iframe_end
func spend(amount: float) -> bool:
	if actor.stamina+0.001<amount:
		if dry_feedback_clock<=0:
			actor.combat_feedback.emit("exhausted",actor.global_position,false)
			dry_feedback_clock = 0.5
		return false
	actor.stamina = maxf(0,actor.stamina-amount)
	regen_clock = tuning.regen_delay
	actor.stamina_changed.emit(actor.stamina,tuning.max_stamina)
	return true
func request(action: String) -> bool:
	if actor.dead or not actor.controls_enabled or actor.get_tree().paused:
		return false
	if state=="move":
		return begin(action,1)
	if state in ["attack","dodge"] and duration-elapsed<=tuning.buffer_window:
		queued = action
		queued_dodge_direction = intended_dodge_direction() if action=="dodge" else Vector3.INF
		queue_ttl = tuning.buffer_window+0.02
	return false
func intended_dodge_direction() -> Vector3:
	var direction: Vector3 = actor.movement_direction()
	if direction.length_squared()<0.01: direction = actor.visual.global_basis.z
	direction.y = 0.0
	return direction.normalized()

func begin(action: String, index: int, requested_direction: Vector3 = Vector3.INF) -> bool:
	if action=="dodge" and not actor.is_on_floor():
		return false
	var data: Dictionary = tuning.heavy_attack if action=="heavy" else tuning.light_attacks[index-1]
	if not spend(tuning.dodge_cost if action=="dodge" else float(data.cost)):
		return false
	elapsed = 0
	kind = action
	queued = ""
	hit_ids.clear()
	if action=="dodge":
		state = "dodge"
		duration = tuning.dodge_duration
		dodge_direction = intended_dodge_direction() if requested_direction==Vector3.INF else requested_direction
		actor.combat_feedback.emit("dodge",actor.global_position,false)
	else:
		state = "attack"
		combo = index if action=="light" else 0
		attack_data = data
		duration = float(data.startup)+float(data.active)+float(data.recovery)
		actor.attack_serial += 1
		if is_instance_valid(actor.targeting.target):
			var to_target: Vector3 = actor.targeting.target.global_position-actor.global_position
			actor.visual.rotation.y = atan2(-to_target.x,-to_target.z)
		actor.visual.play_attack()
		actor.combat_feedback.emit("heavy" if action=="heavy" else "swing",actor.global_position,action=="heavy")
	actor.attack_cooldown = duration
	actor.attack_windup = float(data.startup) if state=="attack" else 0.0
	return true
func reset(next_state: String = "move") -> void:
	state = next_state
	kind = ""
	elapsed = 0
	duration = 0
	queued = ""
	queued_dodge_direction = Vector3.INF
	queue_ttl = 0
	hitstop = 0
	actor.attack_cooldown = 0
	actor.attack_windup = 0
	actor.resolved_serial = actor.attack_serial
func stagger(poise: float) -> void:
	poise_damage += poise
	poise_clock = tuning.poise_reset_delay
	if poise_damage>=tuning.player_poise and state!="dead":
		reset("stagger")
		duration = tuning.stagger_duration
		poise_damage = 0
		actor.combat_feedback.emit("stagger",actor.global_position,true)
func tick(delta: float) -> void:
	dry_feedback_clock = maxf(0,dry_feedback_clock-delta)
	poise_clock = maxf(0,poise_clock-delta)
	if poise_clock<=0:
		poise_damage = move_toward(poise_damage,0,35*delta)
	if hitstop>0:
		hitstop = maxf(0,hitstop-delta)
		return
	regen_clock = maxf(0,regen_clock-delta)
	if regen_clock<=0 and state=="move" and not actor.dead:
		actor.stamina = minf(tuning.max_stamina,actor.stamina+tuning.stamina_regen*delta)
		actor.stamina_changed.emit(actor.stamina,tuning.max_stamina)
	queue_ttl = maxf(0,queue_ttl-delta)
	if queue_ttl<=0:
		queued = ""
	if state in ["move","dead"]:
		return
	elapsed += delta
	if state=="attack":
		actor.attack_cooldown = maxf(0,duration-elapsed)
		actor.attack_windup = maxf(0,float(attack_data.startup)-elapsed)
		if phase()=="active" and elapsed>=float(attack_data.startup)+float(attack_data.active)*0.4:
			actor.resolve_melee_hit()
	if elapsed>=duration:
		if state=="heal": actor.get_tree().call_group("game_session","finish_tonic")
		var next := queued
		var next_direction := queued_dodge_direction
		var index := combo+1 if state=="attack" and kind=="light" and combo<3 and next=="light" else 1
		reset()
		if not next.is_empty():
			begin(next,index,next_direction)
