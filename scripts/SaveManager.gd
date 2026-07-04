extends Node

const SAVE_PATH: String = "user://ashen_realms_save.json"
const TOKEN_MAX: int = 10
const TOKEN_REFILL_SECONDS: int = 1800
const DEV_UNLIMITED_TOKENS: bool = false
const CURRENT_BOOSTER_ID: String = "regne_de_malakor"
const RETIRED_BOOSTER_IDS: Array[String] = [
	"the_shattered_throne",
	"the_kingdom_of_ashes",
	"the_cinderfall_prophecy"
]
const RENAMED_CARD_IDS: Dictionary = {
	"braise_etincelle_vive": "etincelle_vive",
	"braise_morsure_des_braises": "morsure_des_braises",
	"braise_coeur_incandescent": "coeur_incandescent",
	"braise_lame_rougie": "lame_rougie",
	"braise_eruption_cendree": "eruption_cendree",
	"givre_peau_de_glace": "peau_de_glace",
	"givre_eclat_cristallin": "eclat_cristallin",
	"givre_entrave_gelante": "entrave_gelante",
	"givre_armure_du_permafrost": "armure_du_permafrost",
	"givre_mur_de_givre": "mur_de_givre",
	"putrefaction_spores_mordantes": "spores_mordantes",
	"putrefaction_sang_corrompu": "sang_corrompu",
	"putrefaction_lames_septiques": "lames_septiques",
	"putrefaction_miasme_epais": "miasme_epais",
	"putrefaction_couronne_de_vermine": "couronne_de_vermine",
	"ombre_pas_dans_la_brule": "pas_dans_la_brume",
	"ombre_croc_crepusculaire": "croc_crepusculaire",
	"ombre_rituel_du_vide": "rituel_du_vide",
	"ombre_manteau_sans_lune": "manteau_sans_lune",
	"ombre_execution_silencieuse": "execution_silencieuse",
	"aube_lueur_reparatrice": "lueur_reparatrice",
	"aube_lance_solaire": "lance_solaire",
	"aube_bouclier_radiant": "bouclier_radiant",
	"aube_encens_des_etoiles": "encens_des_etoiles",
	"aube_jugement_celeste": "jugement_celeste_rare",
	"nature_seve_vive": "seve_vive",
	"nature_ronces_affamees": "ronces_affamees",
	"nature_graines_du_renouveau": "graines_du_renouveau",
	"nature_ecorce_ancienne": "ecorce_ancienne",
	"nature_colere_sylvestre": "colere_sylvestre",
	"stalactite": "stalactites"
}
const DEFAULT_OPTIONS: Dictionary = {
	"master_volume": 1.0,
	"music_volume": 0.8,
	"sfx_volume": 0.8,
	"fullscreen": false
}

var data: Dictionary = {
	"vestiges": 0,
	"braises": 0,
	"oboles": 0,
	"expedition_tokens": TOKEN_MAX,
	"last_token_refill_unix": 0,
	"completed_dungeons": [],
	"tutorial_status": "not_started",
	"boosters": {},
	"collection": {},
	"custom_decks": [],
	"options": DEFAULT_OPTIONS.duplicate()
}

func _ready() -> void:
	load_game()
	ensure_options()
	refill_tokens()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for key in data.keys():
		if (parsed as Dictionary).has(key):
			data[key] = (parsed as Dictionary)[key]
	if int(data.get("last_token_refill_unix", 0)) <= 0:
		data["last_token_refill_unix"] = current_unix()
	if int(data.get("expedition_tokens", 0)) > TOKEN_MAX:
		data["expedition_tokens"] = TOKEN_MAX
	if not data.has("boosters") or typeof(data["boosters"]) != TYPE_DICTIONARY:
		data["boosters"] = {}
	_migrate_retired_boosters()
	if not data.has("collection") or typeof(data["collection"]) != TYPE_DICTIONARY:
		data["collection"] = {}
	if not data.has("custom_decks") or typeof(data["custom_decks"]) != TYPE_ARRAY:
		data["custom_decks"] = []
	if not data.has("completed_dungeons") or typeof(data["completed_dungeons"]) != TYPE_ARRAY:
		data["completed_dungeons"] = []
	if String(data.get("tutorial_status", "")) not in ["not_started", "completed", "skipped"]:
		data["tutorial_status"] = "not_started"
	_migrate_custom_deck_schema()
	_migrate_renamed_card_ids()
	ensure_options()

func _migrate_retired_boosters() -> void:
	var inventory: Dictionary = data.get("boosters", {}) as Dictionary
	var migrated_count: int = 0
	var changed: bool = false
	for booster_id in RETIRED_BOOSTER_IDS:
		if not inventory.has(booster_id):
			continue
		migrated_count += max(0, int(inventory.get(booster_id, 0)))
		inventory.erase(booster_id)
		changed = true
	if migrated_count > 0:
		inventory[CURRENT_BOOSTER_ID] = int(inventory.get(CURRENT_BOOSTER_ID, 0)) + migrated_count
	if changed:
		save_game()

func _migrate_renamed_card_ids() -> void:
	var changed: bool = false
	var collection: Dictionary = data.get("collection", {}) as Dictionary
	for old_id_value in RENAMED_CARD_IDS:
		var old_id: String = String(old_id_value)
		if not collection.has(old_id):
			continue
		var new_id: String = String(RENAMED_CARD_IDS[old_id])
		collection[new_id] = int(collection.get(new_id, 0)) + int(collection.get(old_id, 0))
		collection.erase(old_id)
		changed = true
	for deck_value in data.get("custom_decks", []):
		var deck: Dictionary = deck_value as Dictionary
		var deck_cards: Array = deck.get("card_ids", []) as Array
		for index in range(deck_cards.size()):
			var old_card_id: String = String(deck_cards[index])
			if RENAMED_CARD_IDS.has(old_card_id):
				deck_cards[index] = String(RENAMED_CARD_IDS[old_card_id])
				changed = true
	if changed:
		save_game()

func _migrate_custom_deck_schema() -> void:
	var changed: bool = false
	for deck_value in data.get("custom_decks", []):
		var deck: Dictionary = deck_value as Dictionary
		if not deck.has("hero_id"):
			var hero_id: String = String(deck.get("hero", ""))
			if hero_id == "" and not (deck.get("heros", []) as Array).is_empty():
				hero_id = String((deck.get("heros", []) as Array)[0])
			deck["hero_id"] = hero_id
			changed = true
		if not deck.has("card_ids"):
			deck["card_ids"] = (deck.get("cards", []) as Array).duplicate() if deck.has("cards") else (deck.get("cartes", []) as Array).duplicate()
			changed = true
		if not deck.has("name"):
			deck["name"] = String(deck.get("nom", deck.get("id", "Deck personnalise")))
			changed = true
		if not deck.has("modifiable") or not bool(deck.get("modifiable", false)):
			deck["modifiable"] = true
			changed = true
		if String(deck.get("side", "")) != "player":
			deck["side"] = "player"
			changed = true
		if String(deck.get("source", "")) != "custom":
			deck["source"] = "custom"
			changed = true
		for legacy_key in ["hero", "heros", "cards", "cartes", "nom"]:
			if deck.has(legacy_key):
				deck.erase(legacy_key)
				changed = true
	if changed:
		save_game()

func save_game() -> void:
	ensure_options()
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))

func ensure_options() -> void:
	if not data.has("options") or typeof(data["options"]) != TYPE_DICTIONARY:
		data["options"] = DEFAULT_OPTIONS.duplicate()
		return
	var options: Dictionary = data["options"] as Dictionary
	for key in DEFAULT_OPTIONS.keys():
		if not options.has(key):
			options[key] = DEFAULT_OPTIONS[key]

func spend_token() -> bool:
	refill_tokens()
	if DEV_UNLIMITED_TOKENS:
		return true
	if int(data.get("expedition_tokens", 0)) <= 0:
		return false
	data["expedition_tokens"] = int(data["expedition_tokens"]) - 1
	save_game()
	return true

func add_token(amount: int) -> void:
	refill_tokens()
	data["expedition_tokens"] = min(TOKEN_MAX, int(data.get("expedition_tokens", 0)) + amount)
	data["last_token_refill_unix"] = current_unix()
	save_game()

func refill_tokens() -> void:
	var tokens: int = int(data.get("expedition_tokens", 0))
	var now: int = current_unix()
	var last_refill: int = int(data.get("last_token_refill_unix", now))
	if tokens >= TOKEN_MAX:
		data["last_token_refill_unix"] = now
		if tokens > TOKEN_MAX:
			data["expedition_tokens"] = TOKEN_MAX
			save_game()
		return
	var elapsed: int = max(0, now - last_refill)
	var gained: int = int(floor(float(elapsed) / float(TOKEN_REFILL_SECONDS)))
	if gained <= 0:
		return
	data["expedition_tokens"] = min(TOKEN_MAX, tokens + gained)
	data["last_token_refill_unix"] = last_refill + gained * TOKEN_REFILL_SECONDS
	if int(data["expedition_tokens"]) >= TOKEN_MAX:
		data["last_token_refill_unix"] = now
	save_game()

func token_label() -> String:
	refill_tokens()
	if DEV_UNLIMITED_TOKENS:
		return "illimites (test)"
	return "%s/%s" % [int(data.get("expedition_tokens", 0)), TOKEN_MAX]

func time_until_next_token() -> int:
	refill_tokens()
	var tokens: int = int(data.get("expedition_tokens", 0))
	if tokens >= TOKEN_MAX:
		return 0
	var now: int = current_unix()
	var last_refill: int = int(data.get("last_token_refill_unix", now))
	var elapsed: int = max(0, now - last_refill)
	return max(0, TOKEN_REFILL_SECONDS - elapsed)

func current_unix() -> int:
	return int(Time.get_unix_time_from_system())

func add_vestiges(amount: int) -> void:
	data["vestiges"] = max(0, int(data.get("vestiges", 0)) + amount)
	save_game()

func spend_vestiges(amount: int) -> bool:
	if int(data.get("vestiges", 0)) < amount:
		return false
	data["vestiges"] = int(data.get("vestiges", 0)) - amount
	save_game()
	return true

func add_braises(amount: int) -> void:
	data["braises"] = max(0, int(data.get("braises", 0)) + amount)
	save_game()

func spend_braises(amount: int) -> bool:
	if int(data.get("braises", 0)) < amount:
		return false
	data["braises"] = int(data.get("braises", 0)) - amount
	save_game()
	return true

func add_oboles(amount: int) -> void:
	data["oboles"] = max(0, int(data.get("oboles", 0)) + amount)
	save_game()

func spend_oboles(amount: int) -> bool:
	if amount < 0 or int(data.get("oboles", 0)) < amount:
		return false
	data["oboles"] = int(data.get("oboles", 0)) - amount
	save_game()
	return true

func booster_count(booster_id: String) -> int:
	if not data.has("boosters") or typeof(data["boosters"]) != TYPE_DICTIONARY:
		data["boosters"] = {}
	return int((data["boosters"] as Dictionary).get(booster_id, 0))

func add_booster(booster_id: String, amount: int = 1) -> void:
	if not data.has("boosters") or typeof(data["boosters"]) != TYPE_DICTIONARY:
		data["boosters"] = {}
	var inventory: Dictionary = data["boosters"] as Dictionary
	inventory[booster_id] = max(0, int(inventory.get(booster_id, 0)) + amount)
	save_game()

func spend_booster(booster_id: String) -> bool:
	if booster_count(booster_id) <= 0:
		return false
	var inventory: Dictionary = data["boosters"] as Dictionary
	inventory[booster_id] = int(inventory.get(booster_id, 0)) - 1
	save_game()
	return true

func add_card_to_collection(card_id: String, amount: int = 1) -> void:
	if not data.has("collection") or typeof(data["collection"]) != TYPE_DICTIONARY:
		data["collection"] = {}
	var col: Dictionary = data["collection"] as Dictionary
	col[card_id] = int(col.get(card_id, 0)) + amount
	save_game()

func get_card_count(card_id: String) -> int:
	if not data.has("collection") or typeof(data["collection"]) != TYPE_DICTIONARY:
		data["collection"] = {}
	return int((data["collection"] as Dictionary).get(card_id, 0))

func complete_dungeon(dungeon_id: String) -> void:
	if not (data["completed_dungeons"] as Array).has(dungeon_id):
		(data["completed_dungeons"] as Array).append(dungeon_id)
	save_game()

func is_dungeon_completed(dungeon_id: String) -> bool:
	if not data.has("completed_dungeons") or typeof(data["completed_dungeons"]) != TYPE_ARRAY:
		data["completed_dungeons"] = []
	return (data["completed_dungeons"] as Array).has(dungeon_id)

func set_tutorial_status(status: String) -> void:
	if status not in ["not_started", "completed", "skipped"]:
		return
	data["tutorial_status"] = status
	save_game()

func tutorial_status() -> String:
	return String(data.get("tutorial_status", "not_started"))

func get_custom_decks() -> Array:
	if not data.has("custom_decks") or typeof(data["custom_decks"]) != TYPE_ARRAY:
		data["custom_decks"] = []
	return data["custom_decks"] as Array

func save_custom_deck(deck_dict: Dictionary) -> void:
	deck_dict["side"] = "player"
	deck_dict["modifiable"] = true
	deck_dict["source"] = "custom"
	var decks: Array = get_custom_decks()
	var updated: bool = false
	for i in range(decks.size()):
		if String((decks[i] as Dictionary).get("id", "")) == String(deck_dict.get("id", "")):
			decks[i] = deck_dict
			updated = true
			break
	if not updated:
		decks.append(deck_dict)
	save_game()
	
func delete_custom_deck(deck_id: String) -> void:
	var decks: Array = get_custom_decks()
	for i in range(decks.size() - 1, -1, -1):
		if String((decks[i] as Dictionary).get("id", "")) == deck_id:
			decks.remove_at(i)
	save_game()
