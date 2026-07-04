extends Node

var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_single_card_catalog()
	_test_deck_foreign_keys()
	_test_booster_foreign_keys()
	_test_monster_and_dungeon_foreign_keys()
	_test_legacy_tables_removed()
	if failures.is_empty():
		print("RELATIONAL_DATA_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _test_single_card_catalog() -> void:
	_expect(GameData.cards.size() == 246, "Le catalogue unique doit contenir 246 cartes")
	_expect(GameData.player_cards.size() == 211, "Le catalogue doit exposer 211 cartes joueur")
	_expect(GameData.enemy_cards.size() == 35, "Le catalogue doit exposer 35 cartes ennemies")
	var ids: Dictionary = {}
	for card_value in GameData.cards:
		var card_data: Dictionary = card_value as Dictionary
		var card_id: String = String(card_data.get("id", ""))
		_expect(card_id != "" and not ids.has(card_id), "ID de carte absent ou duplique : " + card_id)
		ids[card_id] = true
		_expect(String(card_data.get("side", "")) in ["player", "enemy"], "Side invalide pour " + card_id)

func _test_deck_foreign_keys() -> void:
	var directory: DirAccess = DirAccess.open("res://data/decks")
	_expect(directory != null, "Le repertoire relationnel des decks est absent")
	if directory != null:
		var json_count: int = 0
		for file_name in directory.get_files():
			if String(file_name).ends_with(".json"):
				json_count += 1
		_expect(json_count == 14, "Un fichier doit exister pour chacun des 14 decks integres")
	var all_decks: Array = GameData.decks.duplicate()
	all_decks.append_array(GameData.enemy_decks)
	for deck_value in all_decks:
		var deck_data: Dictionary = deck_value as Dictionary
		var deck_id: String = String(deck_data.get("id", ""))
		_expect(deck_data.has("modifiable") and deck_data.has("card_ids"), "Schema de deck incomplet : " + deck_id)
		var expected_side: String = String(deck_data.get("side", ""))
		for card_id_value in deck_data.get("card_ids", []):
			var card_data: Dictionary = GameData.card(String(card_id_value))
			_expect(not card_data.is_empty(), "Carte inconnue dans " + deck_id + " : " + String(card_id_value))
			_expect(String(card_data.get("side", "")) == expected_side, "Carte du mauvais camp dans " + deck_id)
		if expected_side == "player":
			_expect(not GameData.hero(String(deck_data.get("hero_id", ""))).is_empty(), "hero_id inconnu dans " + deck_id)
	var starter: Dictionary = GameData.deck(GameData.INITIATION_DECK_ID)
	_expect(not GameData.is_deck_modifiable(starter), "Le deck d'initiation doit declarer modifiable=false")

func _test_booster_foreign_keys() -> void:
	var booster_data: Dictionary = GameData.booster("regne_de_malakor")
	var card_ids: Array = booster_data.get("card_ids", []) as Array
	_expect(card_ids.size() == 109, "Le booster doit declarer explicitement 109 card_ids")
	var unique_ids: Dictionary = {}
	for card_id_value in card_ids:
		var card_id: String = String(card_id_value)
		var card_data: Dictionary = GameData.card(card_id)
		_expect(not card_data.is_empty() and String(card_data.get("side", "")) == "player", "Cle etrangere invalide dans le booster : " + card_id)
		unique_ids[card_id] = true
	_expect(unique_ids.size() == card_ids.size(), "Le booster contient des card_ids dupliques")

func _test_monster_and_dungeon_foreign_keys() -> void:
	_expect(GameData.roles.size() == 8, "Le catalogue roles.json doit contenir huit roles")
	for monster_value in GameData.monsters:
		var monster_data: Dictionary = monster_value as Dictionary
		var monster_id: String = String(monster_data.get("id", ""))
		_expect(not GameData.enemy_deck(String(monster_data.get("deck_id", ""))).is_empty(), "deck_id invalide pour " + monster_id)
		_expect(not GameData.role(String(monster_data.get("role_id", ""))).is_empty(), "role_id invalide pour " + monster_id)
		_expect(not monster_data.has("combat_deck") and not monster_data.has("brain") and not monster_data.has("role"), "Ancienne relation conservee sur " + monster_id)
	for dungeon_value in GameData.dungeons:
		var dungeon_data: Dictionary = dungeon_value as Dictionary
		var dungeon_id: String = String(dungeon_data.get("id", ""))
		for encounter_value in dungeon_data.get("encounters", []):
			var monster_id: String = String((encounter_value as Dictionary).get("monster_id", ""))
			_expect(not GameData.monster(monster_id).is_empty(), "monster_id invalide dans " + dungeon_id)
		var boss_id: String = String(dungeon_data.get("boss_id", ""))
		_expect(boss_id == "" or not GameData.monster(boss_id).is_empty(), "boss_id invalide dans " + dungeon_id)
		_expect(not dungeon_data.has("liste_rencontres") and not dungeon_data.has("boss_final"), "Ancien schema conserve dans " + dungeon_id)

func _test_legacy_tables_removed() -> void:
	for path in [
		"res://data/booster_spell_pool.json",
		"res://data/decks.json",
		"res://data/enemy_brains.json",
		"res://data/enemy_cards.json",
		"res://data/enemy_decks.json",
		"res://data/heroes.json"
	]:
		_expect(not FileAccess.file_exists(path), "Table legacy encore presente : " + path)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
