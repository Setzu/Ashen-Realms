class_name EnemyUtilityBrain
extends RefCounted

func choose_action(state: CombatDeckState, context: Dictionary, profile: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var best_plan: Dictionary = {
		"type": "pass",
		"score": float(profile.get("pass_bias", 0.0)),
		"card_index": -1,
		"sacrifice_indices": []
	}
	for card_index in range(state.hand.size()):
		var card: Dictionary = GameData.combat_card(String(state.hand[card_index]))
		if card.is_empty():
			continue
		var cost: int = max(0, int(card.get("cost", card.get("cout", 0))))
		var deficit: int = max(0, cost - state.resources)
		var sacrifice_sets: Array = _sacrifice_sets(state, card_index, deficit)
		for sacrifice_indices in sacrifice_sets:
			var score: float = _card_utility(card, context, profile)
			var gained: int = 0
			var sacrifice_penalty: float = 0.0
			for sacrifice_index in sacrifice_indices:
				var sacrificed: Dictionary = GameData.combat_card(String(state.hand[int(sacrifice_index)]))
				gained += _resource_value(sacrificed)
				sacrifice_penalty += max(0.5, _card_utility(sacrificed, context, profile) * float(profile.get("sacrifice_value_scale", 0.35)))
			score -= sacrifice_penalty * _weight(profile, "sacrifice_cost", 1.0)
			score -= float(max(0, gained - deficit)) * _weight(profile, "overpay", 0.35)
			score -= float(sacrifice_indices.size()) * _weight(profile, "hand_loss", 0.2)
			score += rng.randf_range(-float(profile.get("score_noise", 0.0)), float(profile.get("score_noise", 0.0)))
			if score > float(best_plan.get("score", 0.0)):
				best_plan = {
					"type": "play",
					"score": score,
					"card_index": card_index,
					"sacrifice_indices": sacrifice_indices.duplicate()
				}
	return best_plan

func _sacrifice_sets(state: CombatDeckState, played_index: int, deficit: int) -> Array:
	if deficit <= 0:
		return [[]]
	var available_indices: Array = []
	for i in range(state.hand.size()):
		if i != played_index:
			available_indices.append(i)
	var valid_sets: Array = []
	for mask in range(1, 1 << available_indices.size()):
		var selected: Array = []
		var generated: int = 0
		for bit in range(available_indices.size()):
			if mask & (1 << bit):
				var hand_index: int = int(available_indices[bit])
				selected.append(hand_index)
				generated += _resource_value(GameData.combat_card(String(state.hand[hand_index])))
		if generated >= deficit:
			valid_sets.append(selected)
	return valid_sets

func _card_utility(card: Dictionary, context: Dictionary, profile: Dictionary) -> float:
	var score: float = 0.0
	var card_type: String = String(card.get("type", "")).to_lower()
	var groups: Array = []
	if card_type == "talisman":
		groups.append(card.get("effets_persistants", []))
		groups.append(card.get("persistentEffects", []))
	else:
		groups.append(card.get("effets", []))
		groups.append(card.get("effects", []))
	for group in groups:
		for effect_value in group:
			var effect: Dictionary = effect_value as Dictionary
			var kind: String = String(effect.get("type", "")).to_lower()
			var value: int = int(effect.get("value", effect.get("valeur", 0)))
			var target: String = String(effect.get("target", effect.get("cible", ""))).to_lower()
			var targets_self: bool = target in ["soi", "self", "source", "ennemi", "enemy"]
			match kind:
				"degats", "damage":
					var raw_damage: int = value + int(context.get("enemy_attack", 0))
					var damage: int = max(1, raw_damage - int(context.get("hero_defense", 0))) if raw_damage > 0 else 0
					score += float(damage) * _weight(profile, "damage", 1.0)
					if damage >= int(context.get("hero_hp", 1)):
						score += _weight(profile, "lethal", 30.0)
				"soin", "heal", "soin_passif":
					var missing_hp: int = max(0, int(context.get("enemy_max_hp", 1)) - int(context.get("enemy_hp", 1)))
					score += float(min(value, missing_hp)) * _weight(profile, "healing", 1.0)
				"armure", "block", "defense":
					score += float(value) * _weight(profile, "defense", 1.0) * _threat_multiplier(context)
				"pioche", "draw":
					score += float(value) * _weight(profile, "draw", 1.0)
				"ressource", "resource":
					score += float(value) * _weight(profile, "resource", 1.0)
				"attaque", "attack":
					score += float(value) * _weight(profile, "buff", 1.0)
				"statut", "status":
					score += float(max(1, value)) * _weight(profile, "buff" if targets_self else "control", 1.0)
				"reinitialisation_defense", "reset_defense":
					score += float(int(context.get("hero_defense", 0))) * _weight(profile, "control", 1.0)
	if card_type in ["arme", "armure", "talisman"]:
		score += _weight(profile, "permanent", 2.0)
	var tag_weights: Dictionary = profile.get("tag_weights", {}) as Dictionary
	for tag_value in card.get("ai_tags", []):
		score += float(tag_weights.get(String(tag_value), 0.0))
	return score

func _threat_multiplier(context: Dictionary) -> float:
	var max_hp: float = max(1.0, float(context.get("enemy_max_hp", 1)))
	var hp_ratio: float = clamp(float(context.get("enemy_hp", 1)) / max_hp, 0.0, 1.0)
	return 1.0 + (1.0 - hp_ratio)

func _resource_value(card: Dictionary) -> int:
	return max(0, int(card.get("resourceValue", card.get("valeur_de_ressource", 0))))

func _weight(profile: Dictionary, key: String, fallback: float) -> float:
	var weights: Dictionary = profile.get("weights", {}) as Dictionary
	return float(weights.get(key, fallback))
