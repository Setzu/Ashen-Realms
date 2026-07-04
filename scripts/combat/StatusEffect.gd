class_name StatusEffect
extends RefCounted

var id: String = ""
var display_name: String = ""
var description: String = ""
var value: int = 0
var remaining_turns: int = 0
var owner_id: String = ""
var management: String = "independent"
var duration_tick: String = "on_turn_end"
var callbacks: Dictionary = {}
var icon_path: String = ""
var icon_region: Rect2 = Rect2()

static func from_definition(definition: Dictionary, effect_owner: String, effect_value: int = -1, duration: int = -1) -> StatusEffect:
	var effect: StatusEffect = StatusEffect.new()
	effect.id = String(definition.get("id", ""))
	effect.display_name = String(definition.get("nom", effect.id))
	effect.description = String(definition.get("description", ""))
	var uses_value: bool = bool(definition.get("utilise_valeur", true))
	effect.value = (int(definition.get("valeur", 0)) if effect_value < 0 else effect_value) if uses_value else 0
	effect.remaining_turns = int(definition.get("duree", 0)) if duration < 0 else duration
	effect.owner_id = effect_owner
	effect.management = String(definition.get("gestion", "independent"))
	effect.duration_tick = String(definition.get("decompte", "on_turn_end"))
	effect.callbacks = (definition.get("callbacks", {}) as Dictionary).duplicate(true)
	effect.icon_path = String(definition.get("icone", ""))
	var region_values: Variant = definition.get("region_icone", null)
	if typeof(region_values) == TYPE_ARRAY and (region_values as Array).size() >= 4:
		var values: Array = region_values as Array
		effect.icon_region = Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
	return effect

func refresh_from(definition: Dictionary, effect_owner: String, effect_value: int = -1, duration: int = -1) -> void:
	var replacement: StatusEffect = StatusEffect.from_definition(definition, effect_owner, effect_value, duration)
	id = replacement.id
	display_name = replacement.display_name
	description = replacement.description
	value = replacement.value
	remaining_turns = replacement.remaining_turns
	owner_id = replacement.owner_id
	management = replacement.management
	duration_tick = replacement.duration_tick
	callbacks = replacement.callbacks
	icon_path = replacement.icon_path
	icon_region = replacement.icon_region

func tooltip_text() -> String:
	var lines: Array[String] = [display_name, description]
	if value != 0:
		lines.append("Valeur : %s" % value)
	if remaining_turns > 0:
		lines.append("Tours restants : %s" % remaining_turns)
	elif remaining_turns < 0:
		lines.append("Duree : jusqu'a declenchement")
	return "\n".join(PackedStringArray(lines))

func is_expired() -> bool:
	return remaining_turns == 0
