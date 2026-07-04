class_name EnemyTurnController
extends RefCounted

var _brain: EnemyUtilityBrain = EnemyUtilityBrain.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _remaining_actions: int = 0

func setup(seed_value: int) -> void:
	_rng.seed = seed_value

func execute_turn(runtime, state: CombatDeckState, profile: Dictionary) -> Array:
	var events: Array = []
	begin_turn(runtime, state, profile)
	while _remaining_actions > 0:
		var plan: Dictionary = preview_next_action(runtime, state, profile)
		if plan.is_empty():
			break
		var event: Dictionary = commit_next_action(runtime, state, plan)
		if event.is_empty():
			break
		events.append(event)
	return events

func begin_turn(runtime, state: CombatDeckState, profile: Dictionary) -> int:
	_remaining_actions = max(1, int(profile.get("max_actions", 4)))
	var drawn: int = state.start_turn()
	if drawn > 0:
		runtime.log_combat("%s pioche %s carte(s)." % [runtime.enemy_name(), drawn])
	return drawn

func preview_next_action(runtime, state: CombatDeckState, profile: Dictionary) -> Dictionary:
	if _remaining_actions <= 0 or runtime.combat_has_ended():
		return {}
	var context: Dictionary = runtime.build_enemy_decision_context()
	var plan: Dictionary = _brain.choose_action(state, context, profile, _rng)
	if String(plan.get("type", "pass")) != "play":
		_remaining_actions = 0
		return {}
	return plan

func commit_next_action(runtime, state: CombatDeckState, plan: Dictionary) -> Dictionary:
	if _remaining_actions <= 0:
		return {}
	_remaining_actions -= 1
	return _commit_plan(runtime, state, plan)

func _commit_plan(runtime, state: CombatDeckState, plan: Dictionary) -> Dictionary:
	var card_index: int = int(plan.get("card_index", -1))
	if card_index < 0 or card_index >= state.hand.size():
		return {}
	var original_hand: Array = state.hand.duplicate()
	var card_id: String = String(original_hand[card_index])
	var card: Dictionary = GameData.combat_card(card_id)
	if card.is_empty():
		return {}
	var sacrifice_lookup: Dictionary = {}
	for index_value in plan.get("sacrifice_indices", []):
		var sacrifice_index: int = int(index_value)
		if sacrifice_index != card_index:
			sacrifice_lookup[sacrifice_index] = true
	var remaining_hand: Array = []
	var sacrificed_cards: Array = []
	var generated_resources: int = 0
	for i in range(original_hand.size()):
		var current_id: String = String(original_hand[i])
		if i == card_index:
			continue
		if sacrifice_lookup.has(i):
			var sacrificed_card: Dictionary = GameData.combat_card(current_id)
			generated_resources += max(0, int(sacrificed_card.get("resourceValue", sacrificed_card.get("valeur_de_ressource", 0))))
			sacrificed_cards.append(current_id)
			state.move_to_discard(current_id)
		else:
			remaining_hand.append(current_id)
	state.hand = remaining_hand
	state.resources += generated_resources
	var cost: int = max(0, int(card.get("cost", card.get("cout", 0))))
	if state.resources < cost:
		return {}
	state.resources -= cost
	if not sacrificed_cards.is_empty():
		runtime.log_combat("%s sacrifie %s carte(s) pour +%s ressource(s)." % [runtime.enemy_name(), sacrificed_cards.size(), generated_resources])
	var previous_card_vfx: String = String(runtime.current_card_vfx)
	runtime.current_card_vfx = runtime.resolve_card_vfx(card)
	var effect_events: Array = CardEffectResolver.resolve_card(runtime, "enemy", card)
	runtime.current_card_vfx = previous_card_vfx
	var card_type: String = String(card.get("type", "")).to_lower()
	if card_type in ["arme", "armure", "talisman"]:
		state.move_to_permanents(card_id)
	else:
		state.move_to_discard(card_id)
	runtime.log_combat("%s joue %s." % [runtime.enemy_name(), runtime.card_label(card)])
	return {
		"type": "enemy_card_played",
		"card_id": card_id,
		"sacrificed_cards": sacrificed_cards,
		"resources_generated": generated_resources,
		"score": float(plan.get("score", 0.0)),
		"effects": effect_events
	}
