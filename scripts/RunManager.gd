extends Node

signal setup_changed
signal combat_started
signal combat_updated
signal combat_won
signal dungeon_event_started
signal dungeon_event_updated
signal run_finished(victory: bool)
signal entity_damaged(entity_type: String, amount: int)
signal guard_broken(entity_type: String)
signal play_vfx(vfx_name: String, target_entity: String)
signal tutorial_updated

const HAND_SIZE: int = 5
const BASE_RESOURCE_PER_TURN: int = 1
const TALISMAN_SLOT_COUNT: int = 3
const OBOLES_PER_ENCOUNTER_TIER: int = 50

var selected_hero_id: String = ""
var selected_deck_id: String = ""
var selected_modifier_id: String = ""
var selected_dungeon_id: String = ""

var active: bool = false
var victory: bool = false
var end_reason: String = ""
var dungeon: Dictionary = {}
var combat_board_path: String = ""
var hero: Dictionary = {}
var deck: Dictionary = {}
var modifier: Dictionary = {}
var encounters: Array = []
var encounter_index: int = 0
var active_encounter: Dictionary = {}
var scheduled_events: Dictionary = {}
var completed_event_ids: Array[String] = []
var current_event: Dictionary = {}
var current_encounter_is_event: bool = false
var merchant_inventory: Array = []
var campfire_healed: int = 0

var hero_max_hp: int = 1
var hero_hp: int = 1
var hero_attack: int = 0
var hero_defense_base: int = 0
var hero_defense_temp: int = 0
var resources: int = 0

var draw_pile: Array = []
var hand: Array = []
var discard_pile: Array = []
var played_equipment: Array = []
var equipment_slots: Dictionary = {}
var item_slots: Array = []
var active_talismans: Array = []
var current_card_vfx: String = ""

var enemy: Dictionary = {}
var enemy_hp: int = 1
var enemy_defense: int = 0
var enemy_attack_bonus: int = 0
var enemy_statuses: Array = []
var hero_statuses: Array = []
var enemy_intent: Dictionary = {}
var enemy_pattern_index: int = 0
var enemy_deck_state: CombatDeckState
var enemy_brain_profile: Dictionary = {}
var enemy_turn_controller: EnemyTurnController
var enemy_action_events: Array = []

var vestiges_earned: int = 0
var oboles_earned: int = 0
var tier_token_reward: int = 0
var tier_booster_reward: int = 0
var event_tokens_earned: int = 0
var current_encounter_reward: int = 0
var current_encounter_oboles: int = 0
var current_encounter_token_reward: int = 0
var reward_claimed: bool = false
var pending_draw_animation_count: int = 0
var pending_enemy_draw_animation_count: int = 0
var log_lines: Array = []
var hero_rebirth_used: bool = false
var _animated_enemy_turn_started: bool = false
var _animated_enemy_attack_performed: bool = false
var _animated_enemy_attack_blocked: bool = false
var tutorial_controller: TutorialController

func _ready() -> void:
	selected_hero_id = GameData.first_hero_id()
	selected_deck_id = GameData.first_deck_id()
	selected_dungeon_id = GameData.first_dungeon_id()

func select_hero(id: String) -> void:
	selected_hero_id = id
	setup_changed.emit()

func select_deck(id: String) -> void:
	var deck_data: Dictionary = GameData.deck(id)
	if not GameData.is_deck_valid(deck_data):
		return
	selected_deck_id = id
	var deck_hero: String = GameData.deck_hero_id(deck_data)
	if deck_hero != "":
		selected_hero_id = deck_hero
	setup_changed.emit()

func select_modifier(id: String) -> void:
	selected_modifier_id = id
	setup_changed.emit()

func select_dungeon(id: String) -> void:
	selected_dungeon_id = id
	setup_changed.emit()

func can_start() -> bool:
	var selected_dungeon: Dictionary = GameData.dungeon(selected_dungeon_id)
	var deck_id: String = String(selected_dungeon.get("forced_deck_id", selected_deck_id))
	var selected_deck: Dictionary = GameData.deck(deck_id)
	var hero_id: String = GameData.deck_hero_id(selected_deck)
	return not GameData.hero(selected_hero_id).is_empty() \
		and not GameData.hero(hero_id).is_empty() \
		and GameData.is_deck_valid(selected_deck) \
		and not selected_dungeon.is_empty() \
		and GameData.is_dungeon_available(selected_dungeon_id)

func start_run() -> bool:
	if not can_start():
		return false
	var selected_dungeon: Dictionary = GameData.dungeon(selected_dungeon_id)
	var starting_tutorial: bool = bool(selected_dungeon.get("tutorial", false))
	if not starting_tutorial and not SaveManager.spend_token():
		return false
	active = true
	victory = false
	end_reason = ""
	dungeon = selected_dungeon.duplicate(true)
	if starting_tutorial:
		selected_deck_id = String(dungeon.get("forced_deck_id", GameData.INITIATION_DECK_ID))
		deck = GameData.deck(selected_deck_id).duplicate(true)
		selected_hero_id = GameData.deck_hero_id(deck)
	else:
		deck = GameData.deck(selected_deck_id).duplicate(true)
	hero = GameData.hero(selected_hero_id).duplicate(true)
	combat_board_path = _select_combat_board()
	modifier = {} if starting_tutorial else (GameData.monster(selected_modifier_id).duplicate(true) if selected_modifier_id != "" else {})
	encounter_index = 0
	vestiges_earned = 0
	oboles_earned = 0
	tier_token_reward = 0
	tier_booster_reward = 0
	event_tokens_earned = 0
	active_encounter = {}
	scheduled_events = {}
	completed_event_ids = []
	current_event = {}
	current_encounter_is_event = false
	merchant_inventory = []
	campfire_healed = 0
	log_lines = []
	hero_rebirth_used = false
	hero_max_hp = int(hero.get("pv", 1))
	hero_hp = hero_max_hp
	hero_attack = int(hero.get("attaque", 0))
	hero_defense_base = int(hero.get("defense", hero.get("armure", 0)))
	hero_statuses = []
	item_slots = ["", "", ""]
	tutorial_controller = null
	if starting_tutorial:
		tutorial_controller = TutorialController.new()
		tutorial_controller.updated.connect(_relay_tutorial_update)
		tutorial_controller.begin()
	_build_encounters()
	_start_encounter()
	return true

func _select_combat_board() -> String:
	var available: Array[String] = []
	for path_value in dungeon.get("combat_boards", []):
		var configured_path: String = String(path_value)
		if ResourceLoader.exists(configured_path):
			available.append(configured_path)
	if available.is_empty():
		available = GameData.combat_board_paths()
	if available.is_empty():
		return "res://assets/backgrounds/bg_dungeon_combat.jpg"
	return available[randi() % available.size()]

func _build_encounters() -> void:
	encounters = []
	if is_tutorial_run():
		encounters.append({
			"monster_id": String(dungeon.get("boss_id", "")),
			"reward": 0,
			"obole_reward": 0,
			"text": "Une effigie de cendre s'eveille. Ecoute la voix du Premier Brasier."
		})
		return
	var difficulty: int = max(1, int(dungeon.get("difficulty", 1)))
	var floor_count: int = dungeon_floor_count_for_tier(difficulty)
	var encounter_pool: Array = []
	for entry in dungeon.get("encounters", []):
		encounter_pool.append((entry as Dictionary).duplicate(true))
	if encounter_pool.is_empty() and String(dungeon.get("boss_id", "")) != "":
		push_error("Le donjon %s ne definit aucune rencontre normale unique." % dungeon.get("id", ""))
	if not encounter_pool.is_empty():
		encounter_pool.shuffle()
		var required_normal_encounters: int = max(0, floor_count - 1)
		if encounter_pool.size() < required_normal_encounters:
			push_error("Le donjon %s demande %s rencontres normales uniques, mais n'en definit que %s." % [dungeon.get("id", ""), required_normal_encounters, encounter_pool.size()])
		for floor_index in range(min(required_normal_encounters, encounter_pool.size())):
			encounters.append((encounter_pool[floor_index] as Dictionary).duplicate(true))
	encounters.append({
		"monster_id": String(dungeon.get("boss_id", "")),
		"reward": int(dungeon.get("base_reward", 0)),
		"text": "Le boss final attend au coeur du donjon."
	})
	if not modifier.is_empty():
		for malus in modifier.get("malus_donjon", []):
			var malus_dict: Dictionary = malus as Dictionary
			if String(malus_dict.get("type", "")) == "ajout_rencontre":
				var added_monster_id: String = String(malus_dict.get("monster_id", ""))
				var already_present: bool = false
				for encounter_value in encounters:
					if String((encounter_value as Dictionary).get("monster_id", "")) == added_monster_id:
						already_present = true
						break
				if added_monster_id == "" or already_present:
					continue
				for i in range(min(min(int(malus_dict.get("quantite", 0)), 1), max(0, encounters.size() - 1))):
					encounters[max(0, encounters.size() - 2 - i)] = {
						"monster_id": added_monster_id,
						"reward": 0,
						"text": "Le modificateur attire une menace supplementaire."
					}
	_schedule_dungeon_events(difficulty, floor_count)

static func dungeon_floor_count_for_tier(tier: int) -> int:
	if tier <= 3:
		return 3
	if tier <= 6:
		return 5
	if tier <= 8:
		return 6
	return 7

static func dungeon_event_count_for_tier(tier: int) -> int:
	if tier <= 3:
		return 0
	if tier <= 6:
		return 1
	if tier <= 8:
		return 2
	return 3

static func dungeon_event_floor_positions(tier: int) -> Array[int]:
	var floor_count: int = dungeon_floor_count_for_tier(tier)
	var event_count: int = dungeon_event_count_for_tier(tier)
	var positions: Array[int] = []
	for event_index in range(event_count):
		positions.append(clampi(int(ceil(float(event_index + 1) * float(floor_count) / float(event_count + 1))), 1, floor_count - 1))
	return positions

func _schedule_dungeon_events(difficulty: int, _floor_count: int) -> void:
	scheduled_events = {}
	var positions: Array[int] = dungeon_event_floor_positions(difficulty)
	var chosen_events: Array = _pick_unique_dungeon_events(positions.size())
	for i in range(min(positions.size(), chosen_events.size())):
		scheduled_events[positions[i]] = (chosen_events[i] as Dictionary).duplicate(true)

func _pick_unique_dungeon_events(amount: int, rng: RandomNumberGenerator = null) -> Array:
	var available: Array = GameData.dungeon_events.duplicate(true)
	var chosen: Array = []
	while chosen.size() < amount and not available.is_empty():
		var total_weight: float = 0.0
		for event_value in available:
			total_weight += max(0.0, float((event_value as Dictionary).get("probability", 0)))
		if total_weight <= 0.0:
			break
		var roll: float = (rng.randf() if rng != null else randf()) * total_weight
		var selected_index: int = available.size() - 1
		for i in range(available.size()):
			roll -= max(0.0, float((available[i] as Dictionary).get("probability", 0)))
			if roll <= 0.0:
				selected_index = i
				break
		chosen.append(available[selected_index])
		available.remove_at(selected_index)
	return chosen

func _start_encounter(encounter_override: Dictionary = {}) -> void:
	if encounter_index >= encounters.size():
		_finish_run(true)
		return
	var encounter: Dictionary = encounter_override if not encounter_override.is_empty() else encounters[encounter_index] as Dictionary
	active_encounter = encounter.duplicate(true)
	enemy = GameData.monster(String(encounter.get("monster_id", ""))).duplicate(true)
	if bool(encounter.get("powerful_boss", false)):
		var difficulty: int = max(1, int(dungeon.get("difficulty", 1)))
		var multiplier: float = 1.0 + float(max(0, difficulty - 4)) * 0.1
		enemy["pv"] = int(round(float(enemy.get("pv", 1)) * multiplier))
		enemy["attaque"] = int(round(float(enemy.get("attaque", 0)) * multiplier))
		enemy["armure"] = int(round(float(enemy.get("armure", 0)) * multiplier))
	enemy_hp = int(enemy.get("pv", 1))
	enemy_defense = int(enemy.get("defense", enemy.get("armure", 0)))
	enemy_attack_bonus = 0
	enemy_statuses = []
	enemy_pattern_index = 0
	_initialize_enemy_card_ai()
	if enemy_uses_card_ai():
		enemy_intent = {}
	else:
		_update_enemy_intent()
	current_encounter_reward = 0
	current_encounter_oboles = 0
	current_encounter_token_reward = 0
	reward_claimed = false
	draw_pile = GameData.deck_cards(deck).duplicate()
	if is_tutorial_guidance_active():
		draw_pile = tutorial_controller.arrange_draw_pile(draw_pile)
	else:
		draw_pile.shuffle()
	hand = []
	discard_pile = []
	played_equipment = []
	equipment_slots = {
		"weapon": "",
		"defense": ""
	}
	active_talismans = []
	_log(String(encounter.get("text", "")))
	if _hero_has_passive("combat_guard"):
		apply_combat_status("hero", "garde", 3)
	if bool(encounter.get("ambush", false)):
		_log("Embuscade ! " + enemy_name() + " prend l'initiative.")
		_execute_ambush_opening_turn()
		if not active:
			return
	_start_hero_turn()
	if not active:
		return
	draw_cards(HAND_SIZE)
	combat_started.emit()
	combat_updated.emit()

func _execute_ambush_opening_turn() -> void:
	hero_defense_temp = hero_defense_base
	_apply_turn_start_statuses("enemy")
	if enemy_hp <= 0:
		_check_combat_end()
		return
	if enemy_uses_card_ai():
		_execute_enemy_card_turn()
	else:
		_execute_enemy_intent()
	StatusSystem.dispatch(enemy_statuses, "on_turn_end")
	if hero_hp <= 0:
		_finish_run(false)

func _start_dungeon_event(event_data: Dictionary) -> void:
	current_event = event_data.duplicate(true)
	var event_id: String = String(current_event.get("id", ""))
	match event_id:
		"campfire":
			var previous_hp: int = hero_hp
			var heal_amount: int = int(ceil(float(hero_max_hp) * float(current_event.get("heal_percent", 100)) / 100.0))
			hero_hp = min(hero_max_hp, hero_hp + heal_amount)
			campfire_healed = hero_hp - previous_hp
			current_event["healed"] = campfire_healed
			dungeon_event_started.emit()
		"merchant":
			_build_merchant_inventory(int(current_event.get("inventory_size", 3)))
			dungeon_event_started.emit()
		"ambush":
			dungeon_event_started.emit()
		"eclipse_herald":
			dungeon_event_started.emit()
		_:
			complete_current_dungeon_event()

func continue_current_dungeon_event() -> void:
	var event_id: String = String(current_event.get("id", ""))
	match event_id:
		"ambush":
			current_encounter_is_event = true
			_start_encounter(_build_ambush_encounter())
		"eclipse_herald":
			current_encounter_is_event = true
			_start_encounter({
				"monster_id": String(current_event.get("monster_id", "monster_eclipse_herald")),
				"reward": int(current_event.get("vestige_reward", 1)),
				"token_reward": int(current_event.get("token_reward", 1)),
				"powerful_boss": true,
				"event_id": event_id,
				"text": "La lumiere s'eteint. Le Heraut de l'Eclipse traverse la pierre pour prononcer votre sentence."
			})
		_:
			complete_current_dungeon_event()

func _build_ambush_encounter() -> Dictionary:
	var candidates: Array = dungeon.get("encounters", []) as Array
	var monster_id: String = ""
	if not candidates.is_empty():
		monster_id = String((candidates[randi() % candidates.size()] as Dictionary).get("monster_id", ""))
	if monster_id == "" and not encounters.is_empty():
		monster_id = String((encounters[0] as Dictionary).get("monster_id", ""))
	return {
		"monster_id": monster_id,
		"reward": 0,
		"ambush": true,
		"event_id": "ambush",
		"text": "Des pas precipites resonnent derriere vous. Une embuscade se referme."
	}

func _build_merchant_inventory(amount: int) -> void:
	merchant_inventory = []
	var candidates: Array = []
	for card_value in GameData.player_cards:
		var card_data: Dictionary = card_value as Dictionary
		if String(card_data.get("type", "")) not in ["Arme", "Armure"]:
			continue
		if GameData.is_initiation_only_content(String(card_data.get("id", ""))):
			continue
		candidates.append(card_data)
	candidates.shuffle()
	for i in range(min(amount, candidates.size())):
		var card_data: Dictionary = candidates[i] as Dictionary
		merchant_inventory.append({
			"card_id": String(card_data.get("id", "")),
			"cost": _merchant_item_cost(card_data),
			"bought": false
		})

func _merchant_item_cost(card_data: Dictionary) -> int:
	var rarity_costs: Dictionary = {
		"common": 75,
		"uncommon": 125,
		"rare": 200,
		"legendary": 350
	}
	return int(rarity_costs.get(String(card_data.get("rarity", "common")), 100))

func merchant_available_oboles() -> int:
	return int(SaveManager.data.get("oboles", 0)) + oboles_earned

func purchase_merchant_item(card_id: String) -> bool:
	var entry_index: int = -1
	for i in range(merchant_inventory.size()):
		var entry: Dictionary = merchant_inventory[i] as Dictionary
		if String(entry.get("card_id", "")) == card_id and not bool(entry.get("bought", false)):
			entry_index = i
			break
	if entry_index < 0:
		return false
	var offer: Dictionary = merchant_inventory[entry_index] as Dictionary
	var cost: int = max(0, int(offer.get("cost", 0)))
	if merchant_available_oboles() < cost:
		return false
	var paid_from_run: int = min(oboles_earned, cost)
	var paid_from_savings: int = cost - paid_from_run
	if paid_from_savings > 0 and not SaveManager.spend_oboles(paid_from_savings):
		return false
	oboles_earned -= paid_from_run
	place_item_equipment(card_id)
	offer["bought"] = true
	merchant_inventory[entry_index] = offer
	_log("Achat chez le marchand : " + card_label(GameData.card(card_id)) + ".")
	dungeon_event_updated.emit()
	return true

func complete_current_dungeon_event() -> void:
	if current_event.is_empty() or current_encounter_is_event:
		return
	var event_id: String = String(current_event.get("id", ""))
	if event_id != "" and event_id not in completed_event_ids:
		completed_event_ids.append(event_id)
	current_event = {}
	merchant_inventory = []
	_start_encounter()

func _initialize_enemy_card_ai() -> void:
	enemy_deck_state = null
	enemy_brain_profile = {}
	enemy_turn_controller = null
	enemy_action_events = []
	pending_enemy_draw_animation_count = 0
	var deck_id: String = String(enemy.get("deck_id", ""))
	var role_id: String = String(enemy.get("role_id", ""))
	if deck_id == "" or role_id == "":
		return
	var card_ids: Array = GameData.enemy_deck_cards(deck_id)
	var profile: Dictionary = GameData.role(role_id)
	if card_ids.is_empty() or profile.is_empty():
		_log("Configuration IA invalide pour " + enemy_name() + ". Retour au comportement legacy.")
		return
	for card_id in card_ids:
		if GameData.combat_card(String(card_id)).is_empty():
			_log("Carte ennemie inconnue: " + String(card_id) + ". Retour au comportement legacy.")
			return
	enemy_deck_state = CombatDeckState.new()
	enemy_deck_state.setup(
		card_ids,
		randi(),
		int(enemy.get("base_resources", BASE_RESOURCE_PER_TURN)),
		int(enemy.get("hand_size", HAND_SIZE))
	)
	pending_enemy_draw_animation_count = enemy_deck_state.draw_to(enemy_deck_state.hand_size)
	enemy_brain_profile = profile.duplicate(true)
	enemy_turn_controller = EnemyTurnController.new()
	enemy_turn_controller.setup(randi())

func draw_cards(amount: int) -> void:
	var drawn_count: int = 0
	for i in range(amount):
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			draw_pile = discard_pile.duplicate()
			draw_pile.shuffle()
			discard_pile = []
			_log("La défausse est melangee pour reformer la pioche.")
		hand.append(draw_pile.pop_back())
		drawn_count += 1
	pending_draw_animation_count = drawn_count
	if drawn_count > 0:
		AudioManager.play_card_draw()

func play_card(index: int) -> void:
	if index < 0 or index >= hand.size():
		return
	var card_id: String = String(hand[index])
	var card: Dictionary = GameData.card(card_id)
	if card.is_empty():
		return
	if not tutorial_allows("play", card_id):
		_reject_tutorial_action()
		return
	var cost: int = effective_card_cost(card)
	if resources < cost:
		_log("Pas assez de ressources.")
		combat_updated.emit()
		return
	resources -= cost
	hand.remove_at(index)
	
	current_card_vfx = resolve_card_vfx(card)
		
	_resolve_card(card)
	current_card_vfx = ""
	_apply_callback_damage("hero", StatusSystem.dispatch(hero_statuses, "on_card_played", {"card_played": true}))
	var card_type: String = String(card.get("type", ""))
	if card_type in ["Arme", "Armure"]:
		played_equipment.append(card_id)
	elif card_type == "Talisman" or card_type == "talisman":
		place_talisman(card_id)
	else:
		discard_pile.append(card_id)
	_record_tutorial_action("play", card_id)
	_check_combat_end()
	combat_updated.emit()

func effective_card_cost(card: Dictionary) -> int:
	var cost: int = int(card.get("cost", card.get("cout", 0)))
	var reduced_tag: String = String(hero.get("reduction_cout_tag", ""))
	if reduced_tag != "" and reduced_tag in (card.get("tags", []) as Array):
		cost -= int(hero.get("reduction_cout", 0))
	var context: Dictionary = StatusSystem.dispatch(hero_statuses, "on_calculate_card_cost", {"cost": cost})
	return max(0, int(context.get("cost", cost)))

func resolve_card_vfx(card: Dictionary) -> String:
	var explicit_vfx: String = String(card.get("vfx", "")).strip_edges().to_lower()
	if explicit_vfx != "":
		return explicit_vfx
	if String(card.get("side", "player")).to_lower() == "enemy":
		return String(enemy.get("vfx", "slash")).strip_edges().to_lower()
	match String(card.get("type", "")).to_lower():
		"arme":
			return "slash"
		"sort":
			return "magic"
		_:
			return "impact"

func discard_card(index: int) -> void:
	if index < 0 or index >= hand.size():
		return
	var card_id: String = String(hand[index])
	var card: Dictionary = GameData.card(card_id)
	if not tutorial_allows("discard", card_id):
		_reject_tutorial_action()
		return
	hand.remove_at(index)
	discard_pile.append(card_id)
	resources += int(card.get("resourceValue", card.get("valeur_de_ressource", 0)))
	_log("Carte défaussée: +" + str(int(card.get("resourceValue", card.get("valeur_de_ressource", 0)))) + " ressource.")
	_record_tutorial_action("discard", card_id)
	combat_updated.emit()

func _resolve_card(card: Dictionary) -> void:
	var card_type: String = String(card.get("type", ""))
	if card_type in ["Arme", "Armure"]:
		var slot_key: String = equipment_slot_key(card)
		if slot_key != "":
			_remove_equipment_bonus(String(equipment_slots.get(slot_key, "")))
			equipment_slots[slot_key] = String(card.get("id", ""))
			_apply_equipment_bonus(String(card.get("id", "")))
		_log(AshenUi.card_type_label(card_type) + " jouée : " + card_label(card))
		return
	if card_type == "Talisman" or card_type == "talisman":
		for effect in card.get("effets_persistants", []):
			_apply_effect(effect as Dictionary)
		for effect in card.get("persistentEffects", []):
			_apply_effect(effect as Dictionary)
		_log("Talisman active: " + card_label(card))
		return
	for effect in card.get("effets", []):
		_apply_effect(effect as Dictionary)
	for effect in card.get("effects", []):
		_apply_effect(effect as Dictionary)
	_log("Carte jouée: " + card_label(card))

func equipment_slot_key(card: Dictionary) -> String:
	var card_type: String = String(card.get("type", "")).to_lower()
	match card_type:
		"arme":
			return "weapon"
		"armure":
			return "defense"
		_:
			return ""

func place_item_equipment(card_id: String) -> void:
	for i in range(item_slots.size()):
		if String(item_slots[i]) == "":
			item_slots[i] = card_id
			_apply_equipment_bonus(card_id)
			return
	_remove_equipment_bonus(String(item_slots[0]))
	item_slots[0] = card_id
	_apply_equipment_bonus(card_id)

func place_talisman(card_id: String) -> void:
	if active_talismans.size() < TALISMAN_SLOT_COUNT:
		active_talismans.append(card_id)
		return
	_remove_talisman_static_effects(String(active_talismans[0]))
	active_talismans[0] = card_id

func _remove_talisman_static_effects(card_id: String) -> void:
	var card: Dictionary = GameData.card(card_id)
	if card.is_empty():
		return
	for group_name in ["effets_persistants", "persistentEffects"]:
		for effect_value in card.get(group_name, []):
			var effect: Dictionary = effect_value as Dictionary
			if String(effect.get("type", "")).to_lower() in ["attaque", "attack"]:
				hero_attack -= int(effect.get("valeur", effect.get("value", 0)))

func _apply_equipment_bonus(card_id: String) -> void:
	var card: Dictionary = GameData.card(card_id)
	if card.is_empty():
		return
	hero_attack += int(card.get("bonusAttack", card.get("bonus_attaque", 0)))
	hero_defense_base += int(card.get("bonusDefense", card.get("bonus_defense", 0)))
	var bonus_hp: int = int(card.get("bonusHp", card.get("bonus_pv", 0)))
	hero_max_hp += bonus_hp
	hero_hp += bonus_hp

func _remove_equipment_bonus(card_id: String) -> void:
	var card: Dictionary = GameData.card(card_id)
	if card.is_empty():
		return
	hero_attack -= int(card.get("bonusAttack", card.get("bonus_attaque", 0)))
	hero_defense_base -= int(card.get("bonusDefense", card.get("bonus_defense", 0)))
	var bonus_hp: int = int(card.get("bonusHp", card.get("bonus_pv", 0)))
	hero_max_hp = max(1, hero_max_hp - bonus_hp)
	hero_hp = min(hero_hp, hero_max_hp)

func _apply_effect(effect: Dictionary) -> void:
	CardEffectResolver.resolve_effect(self, "hero", effect)

func card_label(card: Dictionary) -> String:
	return String(card.get("name", card.get("nom", card.get("id", ""))))

func enemy_name() -> String:
	return String(enemy.get("nom", "Monstre"))

func enemy_uses_card_ai() -> bool:
	return enemy_deck_state != null and enemy_turn_controller != null and not enemy_brain_profile.is_empty()

func effective_attack_for(owner_id: String) -> int:
	return effective_hero_attack() if owner_id == "hero" else effective_enemy_attack()

func damage_combatant(owner_id: String, amount: int) -> int:
	return _damage_hero(amount) if owner_id == "hero" else _damage_enemy(amount)

func heal_combatant(owner_id: String, amount: int) -> int:
	if amount <= 0:
		return 0
	if owner_id == "hero":
		var previous_hero_hp: int = hero_hp
		hero_hp = min(hero_max_hp, hero_hp + amount)
		var restored: int = hero_hp - previous_hero_hp
		if restored > 0 and _hero_has_passive("healing_aegis"):
			apply_combat_status("hero", "egide", 1, -1, "hero")
			_log("Le soin de " + String(hero.get("nom", "Heros")) + " octroie Egide 1.")
		return restored
	var previous_enemy_hp: int = enemy_hp
	var enemy_max_hp: int = int(enemy.get("pv", 1))
	enemy_hp = min(enemy_max_hp, enemy_hp + amount)
	return enemy_hp - previous_enemy_hp

func add_combat_defense(owner_id: String, amount: int) -> int:
	var added: int = max(0, amount)
	if owner_id == "hero":
		hero_defense_temp += added
	else:
		enemy_defense += added
	return added

func draw_for_combatant(owner_id: String, amount: int) -> int:
	if owner_id == "hero":
		var previous_size: int = hand.size()
		draw_cards(amount)
		return hand.size() - previous_size
	if enemy_deck_state == null:
		return 0
	return enemy_deck_state.draw(amount)

func add_combat_resources(owner_id: String, amount: int) -> int:
	var added: int = max(0, amount)
	if owner_id == "hero":
		resources += added
	elif enemy_deck_state != null:
		enemy_deck_state.resources += added
	return added

func modify_combat_attack(owner_id: String, amount: int) -> int:
	if owner_id == "hero":
		hero_attack += amount
		return hero_attack
	enemy_attack_bonus += amount
	return enemy_attack_bonus

func reset_combat_defense(owner_id: String) -> void:
	if owner_id == "hero":
		hero_defense_temp = 0
	else:
		enemy_defense = 0

func remove_combat_status(owner_id: String, status_id: String) -> int:
	var statuses: Array = hero_statuses if owner_id == "hero" else enemy_statuses
	return StatusSystem.remove(statuses, status_id)

func build_enemy_decision_context() -> Dictionary:
	return {
		"hero_hp": hero_hp,
		"hero_max_hp": hero_max_hp,
		"hero_attack": effective_hero_attack(),
		"hero_defense": effective_hero_defense(),
		"hero_hand_size": hand.size(),
		"enemy_hp": enemy_hp,
		"enemy_max_hp": int(enemy.get("pv", 1)),
		"enemy_attack": effective_enemy_attack(),
		"enemy_defense": effective_enemy_defense(),
		"enemy_status_count": enemy_statuses.size(),
		"hero_status_count": hero_statuses.size()
	}

func combat_has_ended() -> bool:
	return not active or hero_hp <= 0 or enemy_hp <= 0

func log_combat(text: String) -> void:
	_log(text)

func _damage_enemy(amount: int) -> int:
	if amount <= 0:
		return 0
	var mitigated: int = max(1, amount + _hero_damage_bonus() - effective_enemy_defense())
	var damage_context: Dictionary = StatusSystem.dispatch(enemy_statuses, "on_before_damage_taken", {"damage": mitigated})
	var dealt: int = max(0, int(damage_context.get("damage", mitigated)))
	
	if effective_enemy_defense() > 0 and dealt > 0 and enemy_defense <= 0:
		guard_broken.emit("enemy")
		
	enemy_hp -= dealt
	if dealt > 0:
		var vfx_to_play: String = current_card_vfx if current_card_vfx != "" else "slash"
		play_vfx.emit(vfx_to_play, "enemy")
	entity_damaged.emit("enemy", dealt)
	StatusSystem.dispatch(enemy_statuses, "on_after_damage_taken", {"damage_taken": dealt, "attack_received": true})
	_apply_callback_damage("hero", StatusSystem.dispatch(hero_statuses, "on_damage_dealt", {"damage_dealt": dealt}))
	if dealt > 0 and _hero_has_passive("wounding_bleed"):
		apply_combat_status("enemy", "saignement", 1, -1, "hero")
	return dealt

func _damage_hero(amount: int) -> int:
	if amount <= 0:
		return 0
	var mitigated: int = max(1, amount - effective_hero_defense())
	var damage_context: Dictionary = StatusSystem.dispatch(hero_statuses, "on_before_damage_taken", {"damage": mitigated})
	var taken: int = max(0, int(damage_context.get("damage", mitigated)))
	
	if effective_hero_defense() > 0 and taken > 0 and hero_defense_temp <= 0:
		guard_broken.emit("hero")
		
	hero_hp -= taken
	if taken > 0:
		var enemy_vfx: String = current_card_vfx if current_card_vfx != "" else String(enemy.get("vfx", "slash"))
		play_vfx.emit(enemy_vfx, "hero")
	entity_damaged.emit("hero", taken)
	hero_defense_temp = max(0, hero_defense_temp - amount)
	StatusSystem.dispatch(hero_statuses, "on_after_damage_taken", {"damage_taken": taken, "attack_received": true})
	_apply_callback_damage("enemy", StatusSystem.dispatch(enemy_statuses, "on_damage_dealt", {"damage_dealt": taken}))
	_apply_enemy_damage_passive(taken)
	_try_hero_rebirth()
	return taken

func _hero_damage_bonus() -> int:
	return int(hero.get("bonus_degats", 0))

func effective_hero_attack() -> int:
	var context: Dictionary = StatusSystem.dispatch(hero_statuses, "on_before_attack", {"attack": hero_attack})
	return max(0, int(context.get("attack", hero_attack)))

func effective_enemy_attack(base_value: int = -1) -> int:
	var attack_value: int = (int(enemy.get("attaque", 0)) if base_value < 0 else base_value) + enemy_attack_bonus
	var context: Dictionary = StatusSystem.dispatch(enemy_statuses, "on_before_attack", {"attack": attack_value})
	return max(0, int(context.get("attack", attack_value)))

func effective_hero_defense() -> int:
	var context: Dictionary = StatusSystem.dispatch(hero_statuses, "on_calculate_defense", {"defense": hero_defense_temp})
	return max(0, int(context.get("defense", hero_defense_temp)))

func effective_enemy_defense() -> int:
	var context: Dictionary = StatusSystem.dispatch(enemy_statuses, "on_calculate_defense", {"defense": enemy_defense})
	return max(0, int(context.get("defense", enemy_defense)))

func is_hero_attack_prevented() -> bool:
	return bool(StatusSystem.dispatch(hero_statuses, "on_before_attack", {"attack": hero_attack}).get("attack_prevented", false))

func is_enemy_attack_prevented() -> bool:
	return bool(StatusSystem.dispatch(enemy_statuses, "on_before_attack", {"attack": int(enemy_intent.get("valeur", 0))}).get("attack_prevented", false))

func preview_hero_attack_damage() -> int:
	if is_hero_attack_prevented():
		return 0
	var attack_value: int = effective_hero_attack()
	if attack_value <= 0:
		return 0
	var mitigated: int = max(1, attack_value + _hero_damage_bonus() - effective_enemy_defense())
	var context: Dictionary = StatusSystem.dispatch(enemy_statuses, "on_before_damage_taken", {"damage": mitigated})
	return max(0, int(context.get("damage", mitigated)))

func preview_enemy_attack_damage() -> int:
	if is_enemy_attack_prevented() or String(enemy_intent.get("type", "")) != "attaque":
		return 0
	var attack_value: int = effective_enemy_attack(int(enemy_intent.get("valeur", 0)))
	if attack_value <= 0:
		return 0
	var mitigated: int = max(1, attack_value - effective_hero_defense())
	var context: Dictionary = StatusSystem.dispatch(hero_statuses, "on_before_damage_taken", {"damage": mitigated})
	return max(0, int(context.get("damage", mitigated)))

func end_turn() -> void:
	if not prepare_end_turn():
		return
	resolve_prepared_end_turn()

func prepare_end_turn() -> bool:
	if not tutorial_allows("end_turn"):
		_reject_tutorial_action()
		return false
	_record_tutorial_action("end_turn")
	return true

func resolve_prepared_end_turn() -> void:
	var hero_attack_blocked: bool = is_hero_attack_prevented()
	if hero_attack_blocked:
		_log(String(hero.get("nom", "Heros")) + " ne peut pas attaquer (Gel).")
	else:
		_resolve_hero_end_turn_attack()
	_apply_callback_damage("hero", StatusSystem.dispatch(hero_statuses, "on_after_attack", {"attack_performed": not hero_attack_blocked}))
	_apply_hero_end_turn_passive()
	StatusSystem.dispatch(hero_statuses, "on_turn_end")
	if hero_hp <= 0:
		_finish_run(false)
		return
	_check_combat_end()
	if not active or enemy_hp <= 0:
		return
	_apply_turn_start_statuses("enemy")
	_check_combat_end()
	if not active or enemy_hp <= 0:
		return
	if enemy_uses_card_ai():
		_execute_enemy_card_turn()
	else:
		_execute_enemy_intent()
	StatusSystem.dispatch(enemy_statuses, "on_turn_end")
	_check_combat_end()
	if not active or enemy_hp <= 0:
		return
	if hero_hp <= 0:
		_finish_run(false)
		return
	_start_hero_turn()
	if not active:
		return
	draw_cards(max(0, HAND_SIZE - hand.size()))
	combat_updated.emit()

func _execute_enemy_card_turn() -> void:
	enemy_action_events = []
	var attack_prevented: bool = is_enemy_attack_prevented()
	if attack_prevented:
		_log(enemy_name() + " est Gelé (l'attaque automatique est bloquée).")
		_apply_callback_damage("enemy", StatusSystem.dispatch(enemy_statuses, "on_after_attack", {"attack_performed": false}))
	enemy_action_events = enemy_turn_controller.execute_turn(self, enemy_deck_state, enemy_brain_profile)
	var attack_performed: bool = false
	for action_value in enemy_action_events:
		var action: Dictionary = action_value as Dictionary
		for effect_value in action.get("effects", []):
			var effect_event: Dictionary = effect_value as Dictionary
			if String(effect_event.get("type", "")) in ["degats", "damage"] and int(effect_event.get("value", 0)) > 0:
				attack_performed = true
	_apply_callback_damage("enemy", StatusSystem.dispatch(enemy_statuses, "on_after_attack", {"attack_performed": attack_performed}))

func begin_animated_enemy_card_turn() -> Dictionary:
	_animated_enemy_turn_started = false
	_animated_enemy_attack_performed = false
	_animated_enemy_attack_blocked = false
	enemy_action_events = []
	if not active or not enemy_uses_card_ai():
		return {"active": false, "drawn": 0, "blocked": false}
	var hero_attack_blocked: bool = is_hero_attack_prevented()
	if hero_attack_blocked:
		_log(String(hero.get("nom", "Heros")) + " ne peut pas attaquer (Gel).")
	else:
		_resolve_hero_end_turn_attack()
	_apply_callback_damage("hero", StatusSystem.dispatch(hero_statuses, "on_after_attack", {"attack_performed": not hero_attack_blocked}))
	StatusSystem.dispatch(hero_statuses, "on_turn_end")
	if hero_hp <= 0:
		_finish_run(false)
		return {"active": false, "drawn": 0, "blocked": false}
	_check_combat_end()
	if not active or enemy_hp <= 0:
		return {"active": false, "drawn": 0, "blocked": false}
	_apply_turn_start_statuses("enemy")
	_check_combat_end()
	if not active or enemy_hp <= 0:
		return {"active": false, "drawn": 0, "blocked": false}
	_animated_enemy_turn_started = true
	_animated_enemy_attack_blocked = is_enemy_attack_prevented()
	if _animated_enemy_attack_blocked:
		_log(enemy_name() + " est Gelé (l'attaque automatique est bloquée).")
		_apply_callback_damage("enemy", StatusSystem.dispatch(enemy_statuses, "on_after_attack", {"attack_performed": false}))
	
	var drawn: int = enemy_turn_controller.begin_turn(self, enemy_deck_state, enemy_brain_profile)
	return {"active": true, "drawn": drawn, "blocked": false}

func preview_animated_enemy_card_action() -> Dictionary:
	if not _animated_enemy_turn_started or combat_has_ended():
		return {}
	var plan: Dictionary = enemy_turn_controller.preview_next_action(self, enemy_deck_state, enemy_brain_profile)
	if plan.is_empty():
		return {}
	var card_index: int = int(plan.get("card_index", -1))
	if card_index < 0 or card_index >= enemy_deck_state.hand.size():
		return {}
	var decorated: Dictionary = plan.duplicate(true)
	decorated["card_id"] = String(enemy_deck_state.hand[card_index])
	var sacrificed_card_ids: Array = []
	for index_value in plan.get("sacrifice_indices", []):
		var sacrifice_index: int = int(index_value)
		if sacrifice_index >= 0 and sacrifice_index < enemy_deck_state.hand.size() and sacrifice_index != card_index:
			sacrificed_card_ids.append(String(enemy_deck_state.hand[sacrifice_index]))
	decorated["sacrificed_card_ids"] = sacrificed_card_ids
	return decorated

func commit_animated_enemy_card_action(plan: Dictionary) -> Dictionary:
	if not _animated_enemy_turn_started or plan.is_empty():
		return {}
	var event: Dictionary = enemy_turn_controller.commit_next_action(self, enemy_deck_state, plan)
	if event.is_empty():
		return {}
	enemy_action_events.append(event)
	for effect_value in event.get("effects", []):
		var effect_event: Dictionary = effect_value as Dictionary
		if String(effect_event.get("type", "")) in ["degats", "damage"] and int(effect_event.get("value", 0)) > 0:
			_animated_enemy_attack_performed = true
	return event

func finish_animated_enemy_card_turn() -> void:
	if not _animated_enemy_turn_started:
		return
	if not _animated_enemy_attack_blocked:
		_apply_callback_damage("enemy", StatusSystem.dispatch(enemy_statuses, "on_after_attack", {"attack_performed": _animated_enemy_attack_performed}))
	StatusSystem.dispatch(enemy_statuses, "on_turn_end")
	_animated_enemy_turn_started = false
	_check_combat_end()
	if not active or enemy_hp <= 0:
		return
	if hero_hp <= 0:
		_finish_run(false)
		return
	_start_hero_turn()
	if not active:
		return
	draw_cards(max(0, HAND_SIZE - hand.size()))
	combat_updated.emit()

func _resolve_hero_end_turn_attack() -> void:
	var attack_value: int = effective_hero_attack()
	if attack_value <= 0:
		_log(String(hero.get("nom", "Heros")) + " attaque, mais son Attaque est reduite a 0.")
		return
	var damage_dealt: int = _damage_enemy(attack_value)
	_log(String(hero.get("nom", "Heros")) + " attaque pour " + str(attack_value) + ". Blessures infligees: " + str(damage_dealt) + ".")
	if damage_dealt > 0 and _hero_has_passive("automatic_fragility"):
		apply_combat_status("enemy", "fragilite", 1, -1, "hero")
		_log("L'attaque automatique applique Fragilite 1.")

func _start_hero_turn(defense_bonus: int = 0) -> void:
	hero_defense_temp = hero_defense_base + defense_bonus
	resources = BASE_RESOURCE_PER_TURN
	_apply_turn_start_statuses("hero")
	if hero_hp <= 0:
		_finish_run(false)

func _update_enemy_intent() -> void:
	var patterns: Array = enemy.get("patterns", [])
	if patterns.is_empty():
		enemy_intent = {"type": "attaque", "valeur": int(enemy.get("attaque", 0))}
	else:
		enemy_intent = patterns[enemy_pattern_index % patterns.size()]

func _execute_enemy_intent() -> void:
	var type: String = String(enemy_intent.get("type", ""))
	var value: int = int(enemy_intent.get("valeur", 0))
	if type == "attaque":
		var attack_prevented: bool = is_enemy_attack_prevented()
		if attack_prevented:
			_log(String(enemy.get("nom", "Monstre")) + " ne peut pas attaquer (Gel).")
		else:
			var effective_value: int = effective_enemy_attack(value)
			var taken: int = _damage_hero(effective_value)
			_log(String(enemy.get("nom", "Monstre")) + " attaque pour " + str(effective_value) + ". Degats subis: " + str(taken) + ".")
			if taken > 0:
				_apply_enemy_intent_status()
		_apply_callback_damage("enemy", StatusSystem.dispatch(enemy_statuses, "on_after_attack", {"attack_performed": not attack_prevented}))
	elif type == "defense":
		apply_combat_status("enemy", "garde", value, -1, "enemy")
		_log(String(enemy.get("nom", "Monstre")) + " gagne Garde " + str(value) + ".")
	elif type == "buff":
		var buff_status_id: String = GameData.status_id(String(enemy_intent.get("statut", "garde")))
		apply_combat_status("enemy", buff_status_id, value, -1, "enemy")
		_log(String(enemy.get("nom", "Monstre")) + " gagne " + String(enemy_intent.get("statut", "Garde")) + " " + str(value) + ".")
	enemy_pattern_index += 1
	_update_enemy_intent()

func _apply_enemy_intent_status() -> void:
	var status_name: String = String(enemy_intent.get("statut", ""))
	if status_name == "":
		return
	var status_value: int = int(enemy_intent.get("valeur_statut", 1))
	apply_combat_status("hero", GameData.status_id(status_name), status_value, -1, "enemy")

func apply_combat_status(owner_id: String, status_id: String, value: int = -1, duration: int = -1, source_owner_id: String = "") -> StatusEffect:
	var definition: Dictionary = GameData.status(status_id)
	if definition.is_empty():
		_log("Statut inconnu: " + status_id)
		return null
	var statuses: Array = hero_statuses if owner_id == "hero" else enemy_statuses
	var applied_status: StatusEffect = StatusSystem.apply(statuses, definition, owner_id, value, duration, source_owner_id)
	if applied_status == null:
		_log(String(definition.get("nom", status_id)) + " est annule par une protection.")
	return applied_status

func _apply_turn_start_statuses(owner_id: String) -> void:
	var statuses: Array = hero_statuses if owner_id == "hero" else enemy_statuses
	_apply_callback_damage(owner_id, StatusSystem.dispatch(statuses, "on_turn_start"))

func _apply_callback_damage(owner_id: String, context: Dictionary) -> void:
	var damage: int = max(0, int(context.get("self_damage", 0)))
	if damage <= 0:
		return
	var statuses: Array = hero_statuses if owner_id == "hero" else enemy_statuses
	var damage_context: Dictionary = StatusSystem.dispatch(statuses, "on_before_damage_taken", {"damage": damage})
	damage = max(0, int(damage_context.get("damage", damage)))
	if owner_id == "hero":
		hero_hp -= damage
		_log(String(hero.get("nom", "Heros")) + " subit " + str(damage) + " degats de statut.")
		_try_hero_rebirth()
	else:
		enemy_hp -= damage
		_log(String(enemy.get("nom", "Monstre")) + " subit " + str(damage) + " degats de statut.")
	StatusSystem.dispatch(statuses, "on_after_damage_taken", {"damage_taken": damage})

func _hero_has_passive(passive_id: String) -> bool:
	return String(hero.get("passive_id", "")) == passive_id

func _apply_hero_end_turn_passive() -> void:
	if _hero_has_passive("defenseed_guard") and String(equipment_slots.get("defense", "")) != "":
		apply_combat_status("hero", "garde", 2, -1, "hero")
		_log(String(hero.get("nom", "Heros")) + " gagne Garde 2 grace a son armure.")

func _try_hero_rebirth() -> bool:
	if hero_hp > 0 or hero_rebirth_used or not _hero_has_passive("dungeon_rebirth"):
		return false
	hero_rebirth_used = true
	hero_hp = max(1, int(ceil(float(hero_max_hp) * 0.5)))
	_log(String(hero.get("nom", "Heros")) + " se reanime avec " + str(hero_hp) + " PV.")
	return true

func _apply_enemy_damage_passive(damage_dealt: int) -> void:
	if damage_dealt <= 0 or String(enemy.get("id", "")) != "monster_crypt_lord" or randf() >= 0.5:
		return
	var status_pool: Array[String] = ["brulure", "poison", "saignement"]
	var status_id: String = status_pool[randi() % status_pool.size()]
	var applied: StatusEffect = apply_combat_status("hero", status_id, 1, -1, "enemy")
	if applied != null:
		_log(String(enemy.get("nom", "Monstre")) + " applique " + applied.display_name + " 1.")


func _check_combat_end() -> void:
	if enemy_hp > 0:
		return
	if reward_claimed:
		return
	reward_claimed = true
	var encounter: Dictionary = active_encounter
	var reward: int = int(encounter.get("reward", 0)) if current_encounter_is_event or encounter_index >= encounters.size() - 1 else 0
	current_encounter_reward = _apply_reward_modifier(reward)
	vestiges_earned += current_encounter_reward
	current_encounter_token_reward = max(0, int(encounter.get("token_reward", 0)))
	event_tokens_earned += current_encounter_token_reward
	current_encounter_oboles = int(encounter.get(
		"obole_reward",
		dungeon.get("obole_reward", max(1, int(dungeon.get("difficulty", 1))) * OBOLES_PER_ENCOUNTER_TIER)
	))
	if is_tutorial_run():
		current_encounter_reward = 0
		current_encounter_token_reward = 0
		current_encounter_oboles = 0
		vestiges_earned = 0
		event_tokens_earned = 0
	current_encounter_oboles = max(0, current_encounter_oboles)
	oboles_earned += current_encounter_oboles
	if not current_encounter_is_event and encounter_index >= encounters.size() - 1:
		encounter_index += 1
		_finish_run(true)
		return
	combat_won.emit()

func continue_after_reward() -> void:
	if current_encounter_is_event:
		var event_id: String = String(current_event.get("id", active_encounter.get("event_id", "")))
		if event_id != "" and event_id not in completed_event_ids:
			completed_event_ids.append(event_id)
		current_encounter_is_event = false
		current_event = {}
		active_encounter = {}
		_start_encounter()
		return
	encounter_index += 1
	if scheduled_events.has(encounter_index):
		_start_dungeon_event(scheduled_events[encounter_index] as Dictionary)
		return
	_start_encounter()

func abandon_dungeon() -> void:
	if not active:
		return
	end_reason = "abandon"
	_finish_run(false)

func _apply_reward_modifier(base_reward: int) -> int:
	var reward: int = base_reward
	if not modifier.is_empty():
		for bonus in modifier.get("bonus_donjon", []):
			var bonus_dict: Dictionary = bonus as Dictionary
			if String(bonus_dict.get("type", "")) == "recompense":
				reward += int(round(float(base_reward) * float(bonus_dict.get("valeur", 0)) / 100.0))
	return reward

func _finish_run(did_win: bool) -> void:
	active = false
	victory = did_win
	if is_tutorial_run():
		end_reason = "victory" if did_win else (end_reason if end_reason != "" else "defeat")
		if did_win:
			SaveManager.set_tutorial_status("completed")
			SaveManager.complete_dungeon(selected_dungeon_id)
		vestiges_earned = 0
		oboles_earned = 0
		tier_token_reward = 0
		tier_booster_reward = 0
		event_tokens_earned = 0
		run_finished.emit(did_win)
		return
	if did_win:
		end_reason = "victory"
	elif end_reason == "":
		end_reason = "defeat"
	if did_win:
		var difficulty: int = max(1, int(dungeon.get("difficulty", 1)))
		var completed_before: Array = (SaveManager.data.get("completed_dungeons", []) as Array).duplicate()
		SaveManager.complete_dungeon(selected_dungeon_id)
		var completed_after: Array = (SaveManager.data.get("completed_dungeons", []) as Array).duplicate()
		var tier_rewards: Dictionary = GameData.tier_completion_rewards(difficulty, completed_before, completed_after)
		tier_token_reward = int(tier_rewards.get("tokens", 0))
		tier_booster_reward = int(tier_rewards.get("boosters", 0))
		if tier_token_reward > 0:
			SaveManager.add_token(tier_token_reward)
			SaveManager.add_booster(SaveManager.CURRENT_BOOSTER_ID, tier_booster_reward)
	if event_tokens_earned > 0:
		SaveManager.add_token(event_tokens_earned)
	SaveManager.add_oboles(oboles_earned)
	SaveManager.add_vestiges(vestiges_earned)
	run_finished.emit(did_win)

func is_tutorial_run() -> bool:
	return bool(dungeon.get("tutorial", false))

func is_tutorial_guidance_active() -> bool:
	return is_tutorial_run() and tutorial_controller != null and tutorial_controller.active

func tutorial_step() -> Dictionary:
	if not is_tutorial_run():
		return {}
	if is_tutorial_guidance_active():
		return tutorial_controller.current_step()
	return {
		"action": "free",
		"card_id": "",
		"title": "A TOI DE JOUER",
		"text": "Les bases sont acquises. Terrasse l'ennemi avec les cartes de ton choix."
	}

func tutorial_allows(action: String, card_id: String = "") -> bool:
	return not is_tutorial_guidance_active() or tutorial_controller.allows(action, card_id)

func _record_tutorial_action(action: String, card_id: String = "") -> void:
	if is_tutorial_guidance_active():
		tutorial_controller.record(action, card_id)

func _reject_tutorial_action() -> void:
	if tutorial_controller != null:
		_log(tutorial_controller.rejection_message())
	combat_updated.emit()

func _relay_tutorial_update() -> void:
	tutorial_updated.emit()

func skip_tutorial() -> void:
	if not active or not is_tutorial_run():
		return
	SaveManager.set_tutorial_status("skipped")
	SaveManager.complete_dungeon(selected_dungeon_id)
	end_reason = "tutorial_skipped"
	active = false
	victory = false
	vestiges_earned = 0
	oboles_earned = 0
	tier_token_reward = 0
	tier_booster_reward = 0
	event_tokens_earned = 0
	run_finished.emit(false)

func _log(text: String) -> void:
	if text == "":
		return
	log_lines.append(text)
	if log_lines.size() > 5:
		log_lines.pop_front()
