# Ashen Realms Prototype

Prototype Godot 4 / GDScript pour valider la boucle principale d'un roguelite deckbuilder dark fantasy.

## Tester

1. Ouvrir le dossier dans Godot 4.
2. Lancer `res://scenes/Main.tscn` avec `F5`.
3. Ouvrir `Donjon`.
4. Choisir un donjon, puis selectionner le deck dans le volet lateral.
5. Cliquer sur `Entrer dans le donjon`.

## Boucle jouable actuelle

- Menu principal avec collection, donjons, decks, boosters, boutique et options.
- Choix d'un donjon puis d'un deck via le volet lateral.
- Creation et modification de decks personnalises.
- Boutique de boosters et inventaire des boosters possedes.
- Entree dans un donjon.
- Succession de 2 rencontres puis 1 boss.
- Combat avec pioche, main, defausse, ressources, Armes, Armures et Talismans persistants.
- Recompense de rencontre et recompense de fin de donjon.
- Oboles gagnees apres chaque rencontre terminee, avec un montant dependant du palier du donjon.
- Premier achevement d'un palier : 1 jeton de donjon et autant de Boosters que le numero du palier. Rejouer un donjon ne rembourse aucun jeton.
- Plateau de combat choisi aleatoirement au lancement de chaque donjon.
- Tutoriel guide et rejouable au palier 0, sans cout d'entree ni recompense.

## Systeme de combat

- Le joueur pioche 5 cartes au debut de chaque combat.
- En fin de tour, la main est completee jusqu'a 5 cartes sans defausser les cartes restantes.
- Le joueur commence chaque tour avec 1 ressource.
- Le heros attaque automatiquement en fin de tour, avec au minimum 1 blessure infligee.
- Defausser une carte donne sa `valeur_de_ressource`.
- Jouer une carte coute son `cout`.
- Les Armes et Armures restent en jeu et modifient les statistiques du heros.
- Les talismans restent en jeu et appliquent leurs effets persistants au moment ou ils sont joues.
- Les Sorts vont en defausse apres usage.
- Si la pioche est vide, la defausse est melangee pour reformer une pioche.
- Les statuts sont representes par `{nom, duree, valeur, effet_applique}`.

## Donnees JSON

- `data/card_schema.json` : documentation des structures.
- `data/cards.json` : catalogue unique des cartes joueur, Heros et ennemi.
- `data/decks/*.json` : un fichier par deck, composé uniquement de `card_ids`.
- `data/boosters.json` : boosters et leurs `card_ids` explicites.
- `data/monsters.json` : monstres avec clés étrangères `deck_id` et `role_id`.
- `data/roles.json` : profils de scoring de l'IA ennemie.
- `data/dungeons.json` : donjons avec `monster_id` et `boss_id`.
- `data/dungeon_events.json` : événements aléatoires et leurs relations.
- `data/statuses.json` : statuts extensibles.
- `data/combat_boards.json` : catalogue des plateaux de combat disponibles.

Les identifiants techniques de rarete sont en anglais (`common`, `uncommon`, `rare`, `legendary`, `primordial`). Leur traduction francaise est reservee a l'interface. Les autres champs historiques du prototype restent en snake_case, par exemple `cout`, `valeur_de_ressource` et `bonus_donjon`.

## Architecture des cartes

Les cartes sont affichees directement par les composants d'interface partages de `scripts/ui/AshenUi.gd`. Le projet ne possede plus de renderer de carte autonome. La reference detaillee est `docs/card_architecture.md`.

Le systeme progressif de cartes et d'IA des monstres est documente dans `docs/enemy_card_ai.md`. Les anciens `patterns` restent disponibles comme solution de repli si une configuration de deck ennemi devient invalide.

## Sauvegarde

La sauvegarde est dans `user://ashen_realms_save.json` et stocke seulement :

- `vestiges`
- `braises`
- `oboles`
- `expedition_tokens`
- `last_token_refill_unix`
- `completed_dungeons`
- `tutorial_status`
- `boosters`
- `collection`
- `custom_decks`
- `options`
