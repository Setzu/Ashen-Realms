extends Node

const CARD_RARITIES: Array[String] = ["common", "uncommon", "rare", "legendary", "primordial"]
const INITIATION_DECK_ID: String = "deck_warden_starter"

var cards: Array = []
var player_cards: Array = []
var heroes: Array = []
var monsters: Array = []
var decks: Array = []
var dungeons: Array = []
var statuses: Array = []
var boosters: Array = []
var enemy_cards: Array = []
var enemy_decks: Array = []
var enemy_brains: Array = []
var roles: Array = []
var combat_boards: Array = []
var dungeon_events: Array = []

var cards_by_id: Dictionary = {}
var heroes_by_id: Dictionary = {}
var monsters_by_id: Dictionary = {}
var decks_by_id: Dictionary = {}
var dungeons_by_id: Dictionary = {}
var statuses_by_id: Dictionary = {}
var boosters_by_id: Dictionary = {}
var enemy_cards_by_id: Dictionary = {}
var enemy_decks_by_id: Dictionary = {}
var enemy_brains_by_id: Dictionary = {}
var roles_by_id: Dictionary = {}
var dungeon_events_by_id: Dictionary = {}
var initiation_only_content_ids: Dictionary = {}

func _ready() -> void:
	load_all()

func load_all() -> void:
	cards = _filter_valid_card_rarities(_load_array("res://data/cards.json"), "res://data/cards.json")
	player_cards = []
	heroes = []
	enemy_cards = []
	for card_value in cards:
		var card_data: Dictionary = card_value as Dictionary
		if String(card_data.get("side", "player")) == "enemy":
			enemy_cards.append(card_data)
		else:
			player_cards.append(card_data)
			if String(card_data.get("type", "")).to_lower() == "heros" and bool(card_data.get("selectable_hero", false)):
				heroes.append(card_data)
	monsters = _load_array("res://data/monsters.json")
	decks = []
	enemy_decks = []
	for deck_value in _load_objects_from_directory("res://data/decks"):
		var deck_data: Dictionary = deck_value as Dictionary
		if String(deck_data.get("side", "player")) == "enemy":
			enemy_decks.append(deck_data)
		else:
			decks.append(deck_data)
	for custom_deck in SaveManager.get_custom_decks():
		decks.append(custom_deck)
	dungeons = _load_array("res://data/dungeons.json")
	statuses = _load_array("res://data/statuses.json")
	boosters = _load_array("res://data/boosters.json")
	roles = _load_array("res://data/roles.json")
	enemy_brains = roles
	combat_boards = _load_array("res://data/combat_boards.json")
	dungeon_events = _load_array("res://data/dungeon_events.json")
	cards_by_id = _index(cards)
	heroes_by_id = _index(heroes)
	monsters_by_id = _index(monsters)
	decks_by_id = _index(decks)
	dungeons_by_id = _index(dungeons)
	statuses_by_id = _index(statuses)
	boosters_by_id = _index(boosters)
	enemy_cards_by_id = _index(enemy_cards)
	enemy_decks_by_id = _index(enemy_decks)
	enemy_brains_by_id = _index(enemy_brains)
	roles_by_id = enemy_brains_by_id
	dungeon_events_by_id = _index(dungeon_events)
	_index_initiation_only_content()
	_validate_enemy_content()
	_validate_relational_content()
	_validate_combat_boards()

func _index_initiation_only_content() -> void:
	initiation_only_content_ids.clear()
	for deck_value in decks:
		var deck_data: Dictionary = deck_value as Dictionary
		if String(deck_data.get("id", "")) != INITIATION_DECK_ID:
			continue
		var hero_id: String = deck_hero_id(deck_data)
		if hero_id != "":
			initiation_only_content_ids[hero_id] = true
		for card_value in deck_cards(deck_data):
			initiation_only_content_ids[String(card_value)] = true
		return

func is_initiation_only_content(content_id: String) -> bool:
	return initiation_only_content_ids.has(content_id)

func is_card_allowed_in_collection(card_data: Dictionary) -> bool:
	if String(card_data.get("side", "player")) != "player":
		return false
	if is_initiation_only_content(String(card_data.get("id", ""))):
		return false
	if String(card_data.get("type", "")).to_lower() == "heros":
		return true
	return not ("starter" in (card_data.get("tags", []) as Array))

func combat_board_paths() -> Array[String]:
	var paths: Array[String] = []
	for board_value in combat_boards:
		var board: Dictionary = board_value as Dictionary
		var path: String = String(board.get("path", ""))
		if path != "" and ResourceLoader.exists(path):
			paths.append(path)
	return paths

func _validate_combat_boards() -> void:
	for board_value in combat_boards:
		var board: Dictionary = board_value as Dictionary
		var path: String = String(board.get("path", ""))
		if path == "" or not ResourceLoader.exists(path):
			push_error("Unknown combat board resource: " + path)

func _load_array(path: String) -> Array:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Missing data file: " + path)
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Expected an array in: " + path)
		return []
	return parsed as Array

func _load_objects_from_directory(path: String) -> Array:
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		push_error("Missing data directory: " + path)
		return []
	var file_names: PackedStringArray = directory.get_files()
	file_names.sort()
	var objects: Array = []
	for file_name in file_names:
		if not String(file_name).ends_with(".json"):
			continue
		var file_path: String = path.path_join(String(file_name))
		var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
		if file == null:
			push_error("Missing data file: " + file_path)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("Expected an object in: " + file_path)
			continue
		objects.append(parsed as Dictionary)
	return objects

func _index(items: Array) -> Dictionary:
	var out: Dictionary = {}
	for item in items:
		var dict: Dictionary = item as Dictionary
		var id: String = String(dict.get("id", ""))
		if id == "" or out.has(id):
			push_error("Missing or duplicate id in data catalog: " + id)
			continue
		out[id] = dict
	return out

func is_card_rarity_valid(card_data: Dictionary) -> bool:
	var rarity: String = String(card_data.get("rarity", ""))
	if rarity not in CARD_RARITIES:
		return false
	return rarity != "primordial" or String(card_data.get("type", "")).to_lower() == "heros"

func _filter_valid_card_rarities(items: Array, source_path: String) -> Array:
	var valid_items: Array = []
	for item_value in items:
		var card_data: Dictionary = item_value as Dictionary
		if is_card_rarity_valid(card_data):
			valid_items.append(card_data)
			continue
		push_error("Invalid card rarity/type in %s for %s: %s / %s" % [
			source_path,
			card_data.get("id", ""),
			card_data.get("rarity", ""),
			card_data.get("type", "")
		])
	return valid_items

func card(id: String) -> Dictionary:
	return cards_by_id.get(id, {})

func combat_card(id: String) -> Dictionary:
	var player_card: Dictionary = cards_by_id.get(id, {})
	if not player_card.is_empty():
		return player_card
	return enemy_cards_by_id.get(id, {})

func enemy_deck(id: String) -> Dictionary:
	return enemy_decks_by_id.get(id, {})

func enemy_deck_cards(id: String) -> Array:
	var deck_data: Dictionary = enemy_deck(id)
	return deck_data.get("card_ids", []) as Array

func enemy_brain(id: String) -> Dictionary:
	return role(id)

func role(id: String) -> Dictionary:
	return roles_by_id.get(id, {})

func _validate_enemy_content() -> void:
	for deck_value in enemy_decks:
		var deck_data: Dictionary = deck_value as Dictionary
		var deck_id: String = String(deck_data.get("id", ""))
		var deck_cards_list: Array = deck_data.get("card_ids", []) as Array
		if deck_id == "" or deck_cards_list.is_empty():
			push_error("Enemy deck must have an id and at least one card: " + deck_id)
			continue
		for card_id_value in deck_cards_list:
			var card_id: String = String(card_id_value)
			if not enemy_cards_by_id.has(card_id):
				push_error("Unknown enemy card in %s: %s" % [deck_id, card_id])
	for monster_value in monsters:
		var monster_data: Dictionary = monster_value as Dictionary
		var combat_deck_id: String = String(monster_data.get("deck_id", ""))
		var role_id: String = String(monster_data.get("role_id", ""))
		if combat_deck_id == "" and role_id == "":
			continue
		if not enemy_decks_by_id.has(combat_deck_id):
			push_error("Unknown deck_id for %s: %s" % [monster_data.get("id", ""), combat_deck_id])
		if not roles_by_id.has(role_id):
			push_error("Unknown role_id for %s: %s" % [monster_data.get("id", ""), role_id])
	for card_value in enemy_cards:
		var card_data: Dictionary = card_value as Dictionary
		for group_name in ["effets", "effets_persistants", "effects", "persistentEffects"]:
			for effect_value in card_data.get(group_name, []):
				var effect: Dictionary = effect_value as Dictionary
				if String(effect.get("type", "")) not in ["statut", "status"]:
					continue
				var resolved_status_id: String = status_id(String(effect.get("statut", effect.get("status", ""))))
				if not statuses_by_id.has(resolved_status_id):
					push_error("Unknown status in enemy card %s: %s" % [card_data.get("id", ""), resolved_status_id])

func _validate_relational_content() -> void:
	for deck_value in decks:
		var deck_data: Dictionary = deck_value as Dictionary
		var deck_id: String = String(deck_data.get("id", ""))
		var hero_id: String = deck_hero_id(deck_data)
		if hero_id == "" or not heroes_by_id.has(hero_id):
			push_error("Unknown hero_id in deck %s: %s" % [deck_id, hero_id])
		for card_id_value in deck_cards(deck_data):
			var card_id: String = String(card_id_value)
			if not cards_by_id.has(card_id) or String((cards_by_id[card_id] as Dictionary).get("side", "player")) != "player":
				push_error("Unknown player card_id in deck %s: %s" % [deck_id, card_id])
	for booster_value in boosters:
		var booster_data: Dictionary = booster_value as Dictionary
		for card_id_value in booster_data.get("card_ids", []):
			var card_id: String = String(card_id_value)
			if not cards_by_id.has(card_id) or String((cards_by_id[card_id] as Dictionary).get("side", "player")) != "player":
				push_error("Unknown player card_id in booster %s: %s" % [booster_data.get("id", ""), card_id])
	var dungeon_owner_by_monster_id: Dictionary = {}
	for dungeon_value in dungeons:
		var dungeon_data: Dictionary = dungeon_value as Dictionary
		var dungeon_id: String = String(dungeon_data.get("id", ""))
		var dungeon_monster_ids: Dictionary = {}
		for encounter_value in dungeon_data.get("encounters", []):
			var monster_id: String = String((encounter_value as Dictionary).get("monster_id", ""))
			if not monsters_by_id.has(monster_id):
				push_error("Unknown monster_id in dungeon %s: %s" % [dungeon_id, monster_id])
			if dungeon_monster_ids.has(monster_id):
				push_error("Duplicate monster_id in dungeon %s: %s" % [dungeon_id, monster_id])
			dungeon_monster_ids[monster_id] = true
		var boss_id: String = String(dungeon_data.get("boss_id", ""))
		if boss_id != "" and not monsters_by_id.has(boss_id):
			push_error("Unknown boss_id in dungeon %s: %s" % [dungeon_id, boss_id])
		if boss_id != "":
			if dungeon_monster_ids.has(boss_id):
				push_error("Boss reused as a normal encounter in dungeon %s: %s" % [dungeon_id, boss_id])
			dungeon_monster_ids[boss_id] = true
		for dungeon_monster_id in dungeon_monster_ids:
			if dungeon_owner_by_monster_id.has(dungeon_monster_id):
				push_error("Monster %s belongs to both dungeon %s and dungeon %s" % [dungeon_monster_id, dungeon_owner_by_monster_id[dungeon_monster_id], dungeon_id])
			else:
				dungeon_owner_by_monster_id[dungeon_monster_id] = dungeon_id
		if not bool(dungeon_data.get("locked", false)):
			if bool(dungeon_data.get("tutorial", false)):
				continue
			var difficulty: int = max(1, int(dungeon_data.get("difficulty", 1)))
			var floor_count: int = 3 if difficulty <= 3 else (5 if difficulty <= 6 else (6 if difficulty <= 8 else 7))
			var normal_encounter_count: int = (dungeon_data.get("encounters", []) as Array).size()
			if normal_encounter_count != floor_count - 1:
				push_error("Dungeon %s requires %s unique normal encounters for tier %s, found %s" % [dungeon_id, floor_count - 1, difficulty, normal_encounter_count])
	for event_value in dungeon_events:
		var event_data: Dictionary = event_value as Dictionary
		var event_monster_id: String = String(event_data.get("monster_id", ""))
		if event_monster_id != "" and not monsters_by_id.has(event_monster_id):
			push_error("Unknown monster_id in event %s: %s" % [event_data.get("id", ""), event_monster_id])

func hero(id: String) -> Dictionary:
	return heroes_by_id.get(id, {})

func monster(id: String) -> Dictionary:
	return monsters_by_id.get(id, {})

func deck(id: String) -> Dictionary:
	return decks_by_id.get(id, {})

func deck_name(deck_data: Dictionary) -> String:
	return String(deck_data.get("name", deck_data.get("nom", deck_data.get("id", ""))))

func deck_cards(deck_data: Dictionary) -> Array:
	var stored_cards: Array = deck_data.get("card_ids", []) as Array
	var normalized_cards: Array = []
	for card_id_value in stored_cards:
		var card_id: String = String(card_id_value)
		normalized_cards.append(String(SaveManager.RENAMED_CARD_IDS.get(card_id, card_id)))
	return normalized_cards

func deck_hero_id(deck_data: Dictionary) -> String:
	return String(deck_data.get("hero_id", ""))

func is_deck_modifiable(deck_data: Dictionary) -> bool:
	return bool(deck_data.get("modifiable", false))

func is_deck_valid(deck_data: Dictionary) -> bool:
	var hero_id: String = deck_hero_id(deck_data)
	if hero_id == "" or hero(hero_id).is_empty():
		return false
	var card_ids: Array = deck_cards(deck_data)
	if card_ids.size() != 20:
		return false
	var counts = {}
	for card_id in card_ids:
		var c_id = String(card_id)
		if card(c_id).is_empty():
			return false
		counts[c_id] = counts.get(c_id, 0) + 1
		if counts[c_id] > 2:
			return false
	return true

func deck_invalid_reason(deck_data: Dictionary) -> String:
	var hero_id: String = deck_hero_id(deck_data)
	if hero_id == "" or hero(hero_id).is_empty():
		return "Heros manquant ou invalide"
	var card_ids: Array = deck_cards(deck_data)
	if card_ids.size() != 20:
		return "Le deck doit contenir exactement 20 cartes (actuel: %d)" % card_ids.size()
	var counts = {}
	for card_id in card_ids:
		var c_id = String(card_id)
		if card(c_id).is_empty():
			return "Carte invalide: " + c_id
		counts[c_id] = counts.get(c_id, 0) + 1
		if counts[c_id] > 2:
			return "Trop d'exemplaires: " + c_id
	return ""



func dungeon(id: String) -> Dictionary:
	return dungeons_by_id.get(id, {})

func dungeon_event(id: String) -> Dictionary:
	return dungeon_events_by_id.get(id, {})

func dungeon_tiers() -> Array:
	var grouped: Dictionary = {}
	var max_difficulty: int = 0
	for dungeon_item in dungeons:
		var dungeon_data: Dictionary = dungeon_item as Dictionary
		var difficulty: int = int(dungeon_data.get("difficulty", 1))
		max_difficulty = max(max_difficulty, difficulty)
		if not grouped.has(difficulty):
			grouped[difficulty] = []
		(grouped[difficulty] as Array).append(dungeon_data)
	var tiers: Array = []
	for difficulty in range(0, max_difficulty + 1):
		tiers.append({
			"difficulty": difficulty,
			"dungeons": grouped.get(difficulty, [])
		})
	return tiers

func is_dungeon_tier_unlocked(dungeon_id: String) -> bool:
	var dungeon_data: Dictionary = dungeon(dungeon_id)
	if dungeon_data.is_empty():
		return false
	return is_dungeon_tier_unlocked_by_difficulty(int(dungeon_data.get("difficulty", 1)))

func is_dungeon_tier_unlocked_by_difficulty(difficulty: int) -> bool:
	var tiers: Array = dungeon_tiers()
	for tier_index in range(tiers.size()):
		var tier: Dictionary = tiers[tier_index] as Dictionary
		if int(tier.get("difficulty", 0)) != difficulty:
			continue
		for previous_index in range(tier_index):
			if not is_dungeon_tier_completed(tiers[previous_index] as Dictionary):
				return false
		return true
	return false

func is_dungeon_tier_completed(tier: Dictionary) -> bool:
	var tier_dungeons: Array = tier.get("dungeons", []) as Array
	if tier_dungeons.is_empty():
		return true
	var playable_count: int = 0
	for dungeon_item in tier_dungeons:
		var dungeon_data: Dictionary = dungeon_item as Dictionary
		if bool(dungeon_data.get("locked", false)):
			continue
		playable_count += 1
		if not SaveManager.is_dungeon_completed(String(dungeon_data.get("id", ""))):
			return false
	return playable_count > 0

func is_dungeon_tier_completed_with(difficulty: int, completed_dungeon_ids: Array) -> bool:
	var found_tier: bool = false
	for dungeon_item in dungeons:
		var dungeon_data: Dictionary = dungeon_item as Dictionary
		if int(dungeon_data.get("difficulty", 1)) != difficulty:
			continue
		if bool(dungeon_data.get("locked", false)):
			continue
		found_tier = true
		if not completed_dungeon_ids.has(String(dungeon_data.get("id", ""))):
			return false
	return found_tier

func is_dungeon_tier_completed_by_difficulty(difficulty: int) -> bool:
	var completed_dungeon_ids: Array = SaveManager.data.get("completed_dungeons", []) as Array
	return is_dungeon_tier_completed_with(difficulty, completed_dungeon_ids)

func tier_completion_rewards(difficulty: int, completed_before: Array, completed_after: Array) -> Dictionary:
	if difficulty <= 0:
		return {"tokens": 0, "boosters": 0}
	var completed_for_first_time: bool = not is_dungeon_tier_completed_with(difficulty, completed_before) \
		and is_dungeon_tier_completed_with(difficulty, completed_after)
	return {
		"tokens": 1 if completed_for_first_time else 0,
		"boosters": max(1, difficulty) if completed_for_first_time else 0
	}

func is_dungeon_available(dungeon_id: String) -> bool:
	var dungeon_data: Dictionary = dungeon(dungeon_id)
	return not dungeon_data.is_empty() \
		and not bool(dungeon_data.get("locked", false)) \
		and is_dungeon_tier_unlocked(dungeon_id)

func status(id: String) -> Dictionary:
	return statuses_by_id.get(id, {})

func status_id(value: String) -> String:
	var normalized: String = value.strip_edges().to_lower()
	if statuses_by_id.has(normalized):
		return normalized
	for status_item in statuses:
		var definition: Dictionary = status_item as Dictionary
		if String(definition.get("nom", "")).strip_edges().to_lower() == normalized:
			return String(definition.get("id", normalized))
	return normalized

func booster(id: String) -> Dictionary:
	return boosters_by_id.get(id, {})

func booster_cards(id: String) -> Array:
	var resolved_cards: Array = []
	for card_id_value in booster(id).get("card_ids", []):
		var card_data: Dictionary = card(String(card_id_value))
		if not card_data.is_empty():
			resolved_cards.append(card_data)
	return resolved_cards

func is_card_allowed_in_booster(card_data: Dictionary, booster_data: Dictionary) -> bool:
	if not is_card_rarity_valid(card_data):
		return false
	if String(card_data.get("side", "player")) != "player":
		return false
	return String(card_data.get("id", "")) in (booster_data.get("card_ids", []) as Array)

func open_booster(booster_id: String) -> Array:
	var b_data: Dictionary = booster(booster_id)
	if b_data.is_empty():
		return []
	var drop_rates: Dictionary = b_data.get("drop_rates", {})
	if drop_rates.is_empty():
		return []
	var cards_by_rarity: Dictionary = {
		"common": [],
		"uncommon": [],
		"rare": [],
		"legendary": [],
		"primordial": []
	}
	
	for card_id_value in b_data.get("card_ids", []):
		var card_dict: Dictionary = card(String(card_id_value))
		if not is_card_allowed_in_booster(card_dict, b_data):
			continue
		var r: String = String(card_dict.get("rarity", "common"))
		if cards_by_rarity.has(r):
			cards_by_rarity[r].append(card_dict)
	
	var pulled_cards: Array = []
	for i in range(5):
		var roll: float = randf() * 100.0
		var selected_rarity: String = "common"
		var sum: float = 0.0
		
		var rarities: Array = ["primordial", "legendary", "rare", "uncommon", "common"]
		for r in rarities:
			sum += float(drop_rates.get(r, 0.0))
			if roll <= sum:
				selected_rarity = r
				break
		
		var pool: Array = cards_by_rarity.get(selected_rarity, [])
		if pool.is_empty():
			pool = cards_by_rarity.get("common", [])
			
		if pool.size() > 0:
			var drawn_card: Dictionary = pool[randi() % pool.size()]
			var c_id: String = String(drawn_card.get("id", ""))
			pulled_cards.append(drawn_card)
			SaveManager.add_card_to_collection(c_id, 1)
			
	return pulled_cards

func first_hero_id() -> String:
	if heroes.is_empty():
		return ""
	return String((heroes[0] as Dictionary).get("id", ""))

func first_deck_id() -> String:
	if decks.is_empty():
		return ""
	return String((decks[0] as Dictionary).get("id", ""))

func first_dungeon_id() -> String:
	if dungeons.is_empty():
		return ""
	return String((dungeons[0] as Dictionary).get("id", ""))
