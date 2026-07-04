extends Node

const BOOSTERS_SCREEN_SCRIPT: Script = preload("res://scripts/ui/BoostersScreen.gd")

const EXPECTED_RARITY_COUNTS := {
	"common": 45,
	"uncommon": 30,
	"rare": 15,
	"legendary": 10
}
const EXPECTED_RESOURCE_VALUES := {
	"common": 1,
	"uncommon": 2,
	"rare": 3,
	"legendary": 4
}
const SUPPORTED_EFFECT_TYPES: Array[String] = [
	"degats",
	"soin",
	"statut",
	"retrait_statut",
	"pioche",
	"ressource"
]

var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_catalog()
	_test_guard_dispels()
	_test_booster_filter()
	_test_new_card_badges()
	_test_initiation_talisman()
	_test_tier_completion_rewards()
	if failures.is_empty():
		print("BOOSTER_SPELL_POOL_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _test_catalog() -> void:
	var booster_spells: Array = []
	for card_value in GameData.booster_cards("regne_de_malakor"):
		if String((card_value as Dictionary).get("type", "")) == "Sort":
			booster_spells.append(card_value)
	_expect(booster_spells.size() == 100, "Le booster doit referencer exactement 100 sorts")
	var rarity_counts: Dictionary = {}
	var ids: Dictionary = {}
	var names: Dictionary = {}
	for card_value in booster_spells:
		var card_data: Dictionary = card_value as Dictionary
		var card_id: String = String(card_data.get("id", ""))
		var card_name: String = String(card_data.get("nom", ""))
		var rarity: String = String(card_data.get("rarity", ""))
		var description: String = String(card_data.get("description", ""))
		var tags: Array = card_data.get("tags", []) as Array
		_expect(card_id != "", "Un sort du pool ne possede pas d'identifiant")
		_expect(not ids.has(card_id), "Identifiant duplique dans le pool : " + card_id)
		ids[card_id] = true
		_expect(card_name != "", "Un sort du pool ne possede pas de nom : " + card_id)
		_expect(not names.has(card_name), "Nom duplique dans le pool : " + card_name)
		names[card_name] = true
		rarity_counts[rarity] = int(rarity_counts.get(rarity, 0)) + 1
		_expect(String(card_data.get("type", "")) == "Sort", card_id + " doit etre de type Sort")
		_expect(GameData.is_card_rarity_valid(card_data), card_id + " possede une rarete invalide")
		_expect(int(card_data.get("cout", 0)) > 0, card_id + " doit avoir un cout positif")
		_expect(int(card_data.get("valeur_de_ressource", 0)) == int(EXPECTED_RESOURCE_VALUES.get(rarity, -1)), card_id + " possede une valeur de ressource incoherente")
		_expect("booster_pool" in tags, card_id + " doit porter le tag booster_pool")
		_expect(String(card_data.get("artwork", "")).begins_with("res://assets/illustrations/spells/%s/" % rarity), card_id + " possede un chemin artwork incoherent")
		_expect(String(card_data.get("illustration", "")).begins_with("res://assets/cards/spells/%s/" % rarity), card_id + " possede un chemin illustration incoherent")
		_expect(not description.contains("."), card_id + " contient un point dans sa description")
		var normalized_description: String = " " + description.to_lower() + " "
		_expect(not normalized_description.contains(" et "), card_id + " utilise la conjonction et")
		_expect(not normalized_description.contains(" puis "), card_id + " utilise la conjonction puis")
		_expect(not normalized_description.contains("a l'ennemi") and not normalized_description.contains("à l'ennemi"), card_id + " precise une cible ennemie evidente")
		for effect_value in card_data.get("effets", []):
			var effect: Dictionary = effect_value as Dictionary
			var effect_type: String = String(effect.get("type", ""))
			_expect(effect_type in SUPPORTED_EFFECT_TYPES, card_id + " utilise un effet non pris en charge : " + effect_type)
			if effect_type == "pioche":
				_expect(int(effect.get("valeur", 0)) <= 1, card_id + " pioche plus d'une carte")
			if effect_type in ["statut", "retrait_statut"]:
				var status_id: String = String(effect.get("statut", ""))
				_expect(GameData.statuses_by_id.has(status_id), card_id + " utilise un statut inconnu : " + status_id)
				if status_id == "gel":
					_expect(not effect.has("valeur") or effect_type == "retrait_statut", card_id + " attribue une valeur a Gel")
	for rarity in EXPECTED_RARITY_COUNTS:
		_expect(int(rarity_counts.get(rarity, 0)) == int(EXPECTED_RARITY_COUNTS[rarity]), "Quantite incorrecte pour la rarete %s" % rarity)

func _test_guard_dispels() -> void:
	var converted_card_ids: Array[String] = [
		"rupture_defensive",
		"aneantissement",
		"brisure_de_garde",
		"chute_du_bastion",
		"effondrement_des_defenses",
		"chute_de_la_citadelle"
	]
	for card_id in converted_card_ids:
		var card: Dictionary = GameData.card(card_id)
		_expect(not card.is_empty(), "Carte de dissipation introuvable : " + card_id)
		_expect(String(card.get("description", "")).begins_with("Dissipe Garde"), card_id + " doit annoncer Dissipe Garde")
		var first_effect: Dictionary = ((card.get("effets", []) as Array)[0] as Dictionary) if not (card.get("effets", []) as Array).is_empty() else {}
		_expect(String(first_effect.get("type", "")) == "retrait_statut", card_id + " doit retirer un Statut")
		_expect(String(first_effect.get("cible", "")) == "ennemi" and String(first_effect.get("statut", "")) == "garde", card_id + " doit dissiper la Garde ennemie")

func _test_booster_filter() -> void:
	var booster_data: Dictionary = GameData.booster("regne_de_malakor")
	_expect(not booster_data.is_empty(), "Le booster regne_de_malakor est introuvable")
	_expect(GameData.is_card_allowed_in_booster(GameData.card("trait_des_ruines"), booster_data), "Un nouveau sort doit etre autorise dans le booster")
	_expect(not GameData.is_card_allowed_in_booster(GameData.card("proto_strike"), booster_data), "Une ancienne carte non-Heros doit etre exclue du booster")
	_expect(not GameData.is_card_allowed_in_booster(GameData.hero("hero_warden"), booster_data), "Le heros du deck d'initiation doit etre exclu du booster")
	_expect(not GameData.is_card_allowed_in_collection(GameData.hero("hero_warden")), "Le heros du deck d'initiation doit etre exclu de la collection")
	_expect(GameData.is_card_allowed_in_booster(GameData.hero("hero_crimson_queen"), booster_data), "Les autres Heros doivent rester dans le booster")
	var initiation_deck: Dictionary = GameData.deck(GameData.INITIATION_DECK_ID)
	_expect(not initiation_deck.is_empty(), "Le deck d'initiation est introuvable")
	for initiation_card_value in GameData.deck_cards(initiation_deck):
		var initiation_card: Dictionary = GameData.card(String(initiation_card_value))
		_expect(not GameData.is_card_allowed_in_booster(initiation_card, booster_data), "Une carte du deck d'initiation reste autorisee dans le booster")
		_expect(not GameData.is_card_allowed_in_collection(initiation_card), "Une carte du deck d'initiation reste visible dans la collection")
	for card_value in GameData.player_cards:
		var card_data: Dictionary = card_value as Dictionary
		if GameData.is_card_allowed_in_booster(card_data, booster_data):
			_expect(String(card_data.get("id", "")) in (booster_data.get("card_ids", []) as Array), "Le booster accepte une carte absente de ses cles etrangeres")

func _test_new_card_badges() -> void:
	var screen: BoostersScreen = BOOSTERS_SCREEN_SCRIPT.new()
	var new_card: Dictionary = GameData.card("trait_des_ruines")
	var owned_card: Dictionary = GameData.card("coup_de_cendre")
	var new_ids: Dictionary = screen._new_card_ids([new_card, new_card, owned_card], {"coup_de_cendre": 2})
	_expect(new_ids.has("trait_des_ruines"), "Une carte absente avant l'ouverture doit recevoir le badge NEW")
	_expect(not new_ids.has("coup_de_cendre"), "Une carte deja possedee ne doit pas recevoir le badge NEW")
	_expect(ResourceLoader.exists("res://assets/ui/badge_new.png"), "L'icone NEW doit etre disponible dans les assets UI")
	var badge: Control = screen._new_badge()
	_expect(badge.z_index > 0 and badge.get_child_count() == 1 and badge.get_child(0) is TextureRect, "Le badge NEW doit etre rendu au-dessus de la carte")
	badge.free()
	screen.free()

func _test_initiation_talisman() -> void:
	var talisman: Dictionary = GameData.card("proto_talisman")
	var effects: Array = talisman.get("effets_persistants", []) as Array
	_expect(String(talisman.get("description", "")) == "+1 ATQ", "Le Talisman Fendu doit annoncer son bonus permanent")
	_expect(effects.size() == 1 and String((effects[0] as Dictionary).get("type", "")) == "attaque", "Le Talisman Fendu ne doit plus utiliser de pioche ponctuelle")

func _test_tier_completion_rewards() -> void:
	var tiers: Array = GameData.dungeon_tiers()
	_expect(not tiers.is_empty() and int((tiers[0] as Dictionary).get("difficulty", -1)) == 0, "La progression doit commencer au palier 0")
	var tutorial_dungeons: Array = (tiers[0] as Dictionary).get("dungeons", []) as Array
	_expect(tutorial_dungeons.size() == 1 and bool((tutorial_dungeons[0] as Dictionary).get("tutorial", false)), "Le palier 0 doit contenir uniquement le tutoriel")
	var tutorial_rewards: Dictionary = GameData.tier_completion_rewards(0, [], ["dungeon_tutorial"])
	_expect(int(tutorial_rewards.get("tokens", -1)) == 0 and int(tutorial_rewards.get("boosters", -1)) == 0, "Le tutoriel ne doit accorder aucune recompense de palier")
	_expect(not GameData.is_dungeon_tier_completed_with(2, []), "Un palier vide de progression ne doit pas etre terminé")
	_expect(not GameData.is_dungeon_tier_completed_with(2, ["dungeon_ashen_plain"]), "Un seul donjon ne doit pas terminer le palier 2")
	_expect(GameData.is_dungeon_tier_completed_with(2, ["dungeon_ashen_plain", "dungeon_bone_crypt"]), "Tous les donjons doivent terminer le palier 2")
	var first_completion: Dictionary = GameData.tier_completion_rewards(2, ["dungeon_ashen_plain"], ["dungeon_ashen_plain", "dungeon_bone_crypt"])
	_expect(int(first_completion.get("tokens", 0)) == 1, "Le premier achevement d'un palier doit octroyer un jeton")
	_expect(int(first_completion.get("boosters", 0)) == 2, "Le palier 2 doit octroyer deux Boosters")
	var repeated_completion: Dictionary = GameData.tier_completion_rewards(2, ["dungeon_ashen_plain", "dungeon_bone_crypt"], ["dungeon_ashen_plain", "dungeon_bone_crypt"])
	_expect(int(repeated_completion.get("tokens", -1)) == 0 and int(repeated_completion.get("boosters", -1)) == 0, "Un palier deja termine ne doit plus donner de recompense")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
