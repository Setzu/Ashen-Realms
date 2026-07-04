class_name CardEffectResolver
extends RefCounted

static func resolve_card(runtime, source_owner_id: String, card: Dictionary) -> Array:
	var events: Array = []
	var card_type: String = String(card.get("type", "")).to_lower()
	var effect_groups: Array = []
	if card_type in ["talisman"]:
		effect_groups.append(card.get("effets_persistants", []))
		effect_groups.append(card.get("persistentEffects", []))
	else:
		effect_groups.append(card.get("effets", []))
		effect_groups.append(card.get("effects", []))
	for group in effect_groups:
		for effect_value in group:
			var event: Dictionary = resolve_effect(runtime, source_owner_id, effect_value as Dictionary)
			if not event.is_empty():
				events.append(event)
	return events

static func resolve_effect(runtime, source_owner_id: String, effect: Dictionary) -> Dictionary:
	var kind: String = String(effect.get("type", "")).to_lower()
	var value: int = int(effect.get("value", effect.get("valeur", 0)))
	var target_owner_id: String = resolve_target(source_owner_id, String(effect.get("target", effect.get("cible", ""))))
	var resolved_value: int = value
	match kind:
		"degats", "damage":
			resolved_value = runtime.damage_combatant(target_owner_id, value + runtime.effective_attack_for(source_owner_id))
		"soin", "heal", "soin_passif":
			resolved_value = runtime.heal_combatant(target_owner_id, value)
		"armure", "block", "defense":
			resolved_value = runtime.add_combat_armor(target_owner_id, value)
		"pioche", "draw":
			resolved_value = runtime.draw_for_combatant(target_owner_id, value)
		"ressource", "resource":
			resolved_value = runtime.add_combat_resources(target_owner_id, value)
		"attaque", "attack":
			resolved_value = runtime.modify_combat_attack(target_owner_id, value)
		"reinitialisation_defense", "reset_defense":
			runtime.reset_combat_defense(target_owner_id)
			resolved_value = 0
		"statut", "status":
			var status_id: String = GameData.status_id(String(effect.get("statut", effect.get("status", ""))))
			var duration: int = int(effect.get("duree", effect.get("duration", -1)))
			var applied = runtime.apply_combat_status(target_owner_id, status_id, value, duration, source_owner_id)
			resolved_value = value if applied != null else 0
		"retrait_statut", "remove_status":
			var removed_status_id: String = GameData.status_id(String(effect.get("statut", effect.get("status", ""))))
			resolved_value = runtime.remove_combat_status(target_owner_id, removed_status_id)
		"initiative":
			resolved_value = 0
		_:
			return {}
	return {
		"type": kind,
		"source": source_owner_id,
		"target": target_owner_id,
		"value": resolved_value
	}

static func resolve_target(source_owner_id: String, raw_target: String) -> String:
	var target: String = raw_target.strip_edges().to_lower()
	match target:
		"soi", "self", "source":
			return source_owner_id
		"adversaire", "opponent":
			return opponent_of(source_owner_id)
		"heros", "hero":
			return "hero"
		"ennemi", "enemy":
			return "enemy"
		_:
			return opponent_of(source_owner_id)

static func opponent_of(owner_id: String) -> String:
	return "enemy" if owner_id == "hero" else "hero"
