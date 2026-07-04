# IA de cartes des monstres

## Responsabilites

- `CombatDeckState` gere uniquement les zones de cartes, la pioche, le remelange et les ressources.
- `CardEffectResolver` applique les effets relativement a une source et une cible.
- `EnemyUtilityBrain` construit et score les plans sans modifier le combat.
- `EnemyTurnController` valide puis execute les sacrifices et les cartes retenues.
- `RunManager` reste l'orchestrateur et conserve un fallback sur `patterns` si une configuration de deck devient invalide.

## Donnees

- `data/cards.json` contient toutes les cartes; `side: "enemy"` identifie celles des monstres.
- `data/decks/*.json` contient un fichier par deck et ses `card_ids`.
- `data/roles.json` contient les poids des roles IA.
- Un monstre active l'IA avec les cles etrangeres `deck_id` et `role_id`.

Les cibles `soi` et `adversaire` sont relatives au proprietaire qui joue la carte. Les anciennes cibles `heros` et `ennemi` restent acceptees pour le contenu existant.

Chaque ennemi pioche sa main initiale de cinq cartes lors de l'ouverture de la rencontre, en meme temps que le joueur. Ses ressources ne sont toutefois rechargees qu'au debut de son propre tour.

## Decision

Le brain compare l'action de passer avec chaque carte jouable. Si une carte est trop chere, il enumere les sous-ensembles des autres cartes de la main capables de produire la ressource manquante. Le score de la carte est diminue par la valeur d'opportunite des sacrifices, le surpaiement et la perte de main.

Le contexte transmis au brain ne contient jamais l'identite des cartes de la main du joueur.

Dans l'interface, le tour est execute carte par carte afin d'animer le tirage, les sacrifices, la revelation de la carte et son impact avant de demander la decision suivante au brain.

## Migration

Les monstres jouables utilisent la nouvelle IA. Chaque famille dispose de cartes et de decks thematiques. Les anciens `patterns` restent presents comme filet de securite et peuvent reprendre le relais en retirant `deck_id` et `role_id` du monstre concerne.

## Tests

La scene `res://scenes/tests/TestEnemyCardAi.tscn` verifie les zones, le remelange, les decks de vingt cartes, les roles de chaque monstre et la production d'un plan avec sacrifices.
