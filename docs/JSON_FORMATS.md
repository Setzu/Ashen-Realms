# Ashen Realms — modèle JSON relationnel

Les fichiers de `data/` sont organisés comme des tables. Chaque définition possède une clé primaire `id`; toute relation utilise une clé étrangère nommée `*_id` ou `*_ids`. Une entité ne doit être définie que dans un seul catalogue.

## Cartes

`data/cards.json` est l’unique catalogue de cartes. Le champ `side` distingue les cartes joueur des cartes ennemies. Les héros sont des cartes de type `Heros`.

```json
{
  "id": "proto_strike",
  "side": "player",
  "nom": "Frappe",
  "type": "Sort",
  "rarity": "common"
}
```

## Decks

Chaque deck possède son propre fichier dans `data/decks/`. Il ne contient aucune définition de carte.

```json
{
  "id": "deck_warden_starter",
  "side": "player",
  "modifiable": false,
  "hero_id": "hero_warden",
  "card_ids": ["proto_strike", "proto_guard"]
}
```

Les decks ennemis utilisent le même format sans `hero_id`, avec `side: "enemy"`.

## Boosters

`data/boosters.json` référence explicitement toutes les cartes disponibles. Aucun tag implicite ne compose le pool.

```json
{
  "id": "regne_de_malakor",
  "card_ids": ["trait_des_ruines", "hero_crimson_queen"],
  "drop_rates": {"common": 60.0, "uncommon": 25.0, "rare": 10.8, "legendary": 4.0, "primordial": 0.2}
}
```

## Monstres et rôles

Les profils IA sont définis dans `data/roles.json`. Un monstre ne stocke que leurs identifiants et celui de son deck.

```json
{
  "id": "monster_ash_thrall",
  "deck_id": "enemy_deck_ash_thrall",
  "role_id": "berserker"
}
```

## Donjons

Les rencontres et le boss sont des relations vers `data/monsters.json`.

```json
{
  "id": "dungeon_initiation",
  "encounters": [
    {"monster_id": "monster_ash_thrall", "reward": 0, "text": "Une silhouette de cendres s'arrache du sol."}
  ],
  "boss_id": "monster_crypt_lord",
  "base_reward": 1
}
```

Le détail exhaustif des relations est maintenu dans `data/card_schema.json`.
