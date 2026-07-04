extends Node

var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_hero_data()
	_test_rarity_rules()
	_test_talisman_fendu()
	_test_crimson_queen()
	_test_elyse()
	_test_ymir()
	_test_silas()
	_test_kaelen()
	_test_ignis()
	if failures.is_empty():
		print("HERO_PASSIVE_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _setup_hero(hero_id: String) -> void:
	RunManager.active = true
	RunManager.hero = GameData.hero(hero_id).duplicate(true)
	RunManager.hero_max_hp = int(RunManager.hero.get("pv", 1))
	RunManager.hero_hp = RunManager.hero_max_hp
	RunManager.hero_attack = int(RunManager.hero.get("attaque", 0))
	RunManager.hero_defense_base = int(RunManager.hero.get("armure", 0))
	RunManager.hero_defense_temp = 0
	RunManager.hero_statuses = []
	RunManager.hero_rebirth_used = false
	RunManager.equipment_slots = {"weapon": "", "defense": ""}
	RunManager.active_talismans = []
	RunManager.enemy = {"id": "test_enemy", "nom": "Cible", "pv": 60, "attaque": 0, "armure": 0, "initiative": 0}
	RunManager.enemy_hp = 60
	RunManager.enemy_defense = 0
	RunManager.enemy_attack_bonus = 0
	RunManager.enemy_statuses = []

func _test_hero_data() -> void:
	_expect(GameData.heroes.size() == 7, "Les sept Heros selectionnables doivent provenir du catalogue unique.")
	for hero_value in GameData.heroes:
		var hero_data: Dictionary = hero_value as Dictionary
		_expect(String(hero_data.get("rarity", "")) == "common", "%s doit etre de rarete common." % hero_data.get("nom", "Heros"))
		_expect(ResourceLoader.exists(String(hero_data.get("illustration", ""))), "Illustration manquante pour %s." % hero_data.get("nom", "Heros"))

func _test_rarity_rules() -> void:
	_expect(GameData.is_card_rarity_valid({"type": "Heros", "rarity": "primordial"}), "Un Heros doit pouvoir etre Primordial.")
	_expect(not GameData.is_card_rarity_valid({"type": "Talisman", "rarity": "primordial"}), "Un Permanent ne doit pas pouvoir etre Primordial.")
	_expect(not GameData.is_card_rarity_valid({"type": "Sort", "rarity": "mythic"}), "Une rarete inconnue doit etre refusee.")
	var shadow_lord: Dictionary = GameData.card("seigneur_des_ombres")
	_expect(String(shadow_lord.get("rarity", "")) == "legendary", "Le Seigneur des Ombres doit etre Legendaire.")
	_expect(int(shadow_lord.get("valeur_de_ressource", 0)) == 4, "Un Seigneur des Ombres Legendaire doit fournir 4 Ressources.")

func _test_talisman_fendu() -> void:
	_setup_hero("hero_warden")
	var base_attack: int = RunManager.hero_attack
	var talisman: Dictionary = GameData.card("proto_talisman")
	RunManager._apply_effect((talisman.get("effets_persistants", []) as Array)[0] as Dictionary)
	RunManager.place_talisman("proto_talisman")
	_expect(RunManager.hero_attack == base_attack + 1, "Le Talisman Fendu doit octroyer +1 ATQ tant qu'il est equipe.")
	RunManager.active_talismans.append("pierre_de_foyer")
	RunManager.active_talismans.append("cristal_de_givre")
	RunManager.place_talisman("pierre_de_foyer")
	_expect(RunManager.hero_attack == base_attack, "Remplacer le Talisman Fendu doit retirer son bonus d'ATQ.")

func _test_crimson_queen() -> void:
	_setup_hero("hero_crimson_queen")
	RunManager._damage_enemy(3)
	_expect(_has_status(RunManager.enemy_statuses, "saignement"), "La Reine pourpre doit appliquer Saignement apres avoir inflige des blessures.")

func _test_elyse() -> void:
	_setup_hero("hero_sister_elyse")
	RunManager.hero_hp -= 6
	RunManager.heal_combatant("hero", 3)
	_expect(_has_status(RunManager.hero_statuses, "egide"), "Le soin d'Elyse doit octroyer Egide.")

func _test_ymir() -> void:
	_setup_hero("hero_ymir_frost_queen")
	RunManager.equipment_slots["defense"] = "cuirasse_de_givre"
	RunManager._apply_hero_end_turn_passive()
	_expect(_has_status(RunManager.hero_statuses, "garde"), "Ymir doit gagner Garde lorsqu'une armure est equipee.")

func _test_silas() -> void:
	_setup_hero("hero_silas_whisper_blade")
	RunManager._resolve_hero_end_turn_attack()
	_expect(_has_status(RunManager.enemy_statuses, "fragilite"), "L'attaque automatique de Silas doit appliquer Fragilite.")

func _test_kaelen() -> void:
	_setup_hero("hero_kaelen_renegade")
	_expect(RunManager._hero_damage_bonus() == 1, "Kaelen doit augmenter les blessures de 1.")

func _test_ignis() -> void:
	_setup_hero("hero_ignis_black_phoenix")
	RunManager._damage_hero(99)
	_expect(RunManager.hero_hp == 15, "Ignis doit revenir avec la moitie de ses 30 PV.")
	RunManager._damage_hero(99)
	_expect(RunManager.hero_hp <= 0, "Ignis ne doit se reanimer qu'une fois par donjon.")

func _has_status(statuses: Array, status_id: String) -> bool:
	for status_value in statuses:
		if status_value is StatusEffect and (status_value as StatusEffect).id == status_id:
			return true
	return false

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
