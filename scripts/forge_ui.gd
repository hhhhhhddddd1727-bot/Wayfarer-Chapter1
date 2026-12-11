extends VBoxContainer
class_name AdventureForgeUI

const Style = preload("res://scripts/ui_style.gd")
const Illustration = preload("res://scripts/forge_illustration.gd")
var game: Node3D
var service := AdventureForge.new()
var illustration: Control
var weapon_name: Label
var current_damage: Label
var next_damage: Label
var costs: Label
var feedback: Label
var upgrade_button: Button
var close_button: Button
var busy := 0.0
var feedback_source := ""
var feedback_arguments: Array = []

func _ready() -> void:
	add_theme_constant_override("separation",12)
	add_child(Style.label("Emberforge",32,Style.GOLD))
	add_child(Style.label("Temper the weapon you have equipped.",18,Style.MUTED))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",24)
	add_child(body)
	illustration = Illustration.new()
	illustration.custom_minimum_size = Vector2(290,280)
	body.add_child(illustration)
	var details := VBoxContainer.new()
	details.custom_minimum_size.x = 440
	details.add_theme_constant_override("separation",16)
	body.add_child(details)
	weapon_name = Style.label("",24,Style.GOLD)
	weapon_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(weapon_name)
	current_damage = Style.label("",19)
	details.add_child(current_damage)
	next_damage = Style.label("",19,Style.GOLD)
	details.add_child(next_damage)
	costs = Style.label("",19)
	details.add_child(costs)
	feedback = Style.label("",17,Style.MUTED)
	feedback.custom_minimum_size.x = 440
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(feedback)
	var actions := HBoxContainer.new()
	add_child(actions)
	upgrade_button = Style.button("Upgrade weapon",upgrade)
	close_button = Style.button("Close forge",game.close_forge)
	actions.add_child(upgrade_button)
	actions.add_child(close_button)
	game.inventory.changed.connect(refresh)
	get_node("/root/Localisation").language_changed.connect(refresh)
	refresh()

func _process(delta: float) -> void:
	if busy<=0: return
	busy = maxf(0,busy-delta)
	if busy==0: refresh()

func refresh() -> void:
	if not is_instance_valid(weapon_name): return
	var bag: AdventureInventory = game.inventory
	var id: String = bag.equipment.weapon
	var level := int(bag.upgrades[id])
	weapon_name.text = "%s +%d" % [tr(bag.definitions[id].name),level]
	var multiplier := bag.multiplier_for(id,level)
	current_damage.text = tr("Current damage: light %d / heavy %d") % [roundi(game.player.combat_config.light_attacks[0].damage*multiplier),roundi(game.player.combat_config.heavy_attack.damage*multiplier)]
	if level<int(service.rules.maximum_level):
		var next := bag.multiplier_for(id,level+1)
		next_damage.text = tr("Next +%d: light %d / heavy %d") % [level+1,roundi(game.player.combat_config.light_attacks[0].damage*next),roundi(game.player.combat_config.heavy_attack.damage*next)]
		var lines: Array[String] = []
		for item in service.cost(bag): lines.append(tr("%s: %d required / %d owned") % [tr(bag.definitions[item].name),int(service.cost(bag)[item]),bag.count(item)])
		costs.text = "\n".join(lines)
	else:
		next_damage.text = tr("Maximum level +3")
		costs.text = ""
	var reason := service.unavailable_reason(bag)
	upgrade_button.disabled = busy>0 or not reason.is_empty()
	feedback.text = get_node("/root/Localisation").format_text(feedback_source,feedback_arguments) if not feedback_source.is_empty() else tr(reason) if not reason.is_empty() else tr("Ready to temper. Each upgrade improves real combat damage.")

func upgrade() -> void:
	if busy>0: return
	var result := service.upgrade(game.inventory)
	if not result.ok:
		feedback_source = result.message
		feedback_arguments = []
		game.get_node("/root/AudioDirector").play_sfx(game.hud,"ui_cancel")
	else:
		busy = 0.85
		illustration.strike()
		feedback_source = "Tempered: %s +%d"
		feedback_arguments = [game.inventory.definitions[result.weapon].name,result.level]
		# The forge is a paused UI, so its sound must use an always-processing voice.
		game.get_node("/root/AudioDirector").play_sfx(game.hud,"forge")
	refresh()
