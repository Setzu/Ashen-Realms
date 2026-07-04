---
name: design-dungeon
description: Concevoir, modifier, équilibrer ou valider les donjons d'Ashen Realms, leurs biomes, leurs rencontres, leurs monstres, leurs Boss, leurs passifs, leurs decks et leurs profils d'IA. Utiliser pour toute tâche touchant `data/dungeons.json`, `data/monsters.json`, `data/cards.json`, `data/decks/`, `data/roles.json`, la progression des paliers ou la difficulté d'un donjon.
---

# Concevoir un donjon d'Ashen Realms

Concevoir le donjon comme un parcours cohérent. Faire dépendre sa difficulté de l'ensemble rencontres, statistiques, passifs, decks, économie et IA, jamais d'une seule valeur numérique.

## Sources obligatoires

Lire avant toute conception ou modification :

1. `ai/skills/core-rules/SKILL.md`
2. `data/dungeons.json`
3. `data/monsters.json`
4. `data/cards.json`
5. `data/decks/`
6. `data/roles.json`
7. `data/statuses.json` si le donjon emploie des Statuts

Consulter `scripts/GameData.gd` et les tests existants avant de modifier une structure ou un identifiant.

## Règles non négociables

- Utiliser `difficulty` comme numéro de palier.
- Réserver le palier 0 au tutoriel et aux rencontres explicitement pédagogiques.
- Rendre tout donjon du palier N strictement plus facile que tout donjon du palier N+1.
- Associer chaque donjon à un biome identifiable visuellement, narrativement et mécaniquement.
- Utiliser des monstres dont l'apparence, les tags, les capacités et le vocabulaire correspondent au biome.
- Donner à chaque monstre et Boss un deck de vingt cartes et un `role_id` valide.
- Faire du Boss la synthèse des mécaniques apprises dans le donjon, avec une variation propre.
- Attribuer à chaque sous-sol de combat un monstre distinct : un `monster_id` ne peut apparaître qu'une fois dans un donjon, Boss compris.
- Réserver chaque monstre à un seul donjon. Ne jamais réutiliser dans un autre donjon un ennemi ou un Boss déjà attribué, même si cet autre donjon est verrouillé.
- Définir exactement `nombre_de_sous_sols - 1` rencontres normales uniques, puis un Boss unique. Ne jamais compter sur `RunManager` pour répéter une rencontre manquante.
- Ne jamais utiliser `locked` pour masquer un équilibrage incomplet.
- Ne jamais annoncer dans un passif un effet absent du code ou des données exécutées.

## Workflow

### 1. Établir le contrat du biome

Définir avant les statistiques :

- environnement, matière, climat et ambiance
- familles de créatures autorisées
- tag principal partagé par le donjon et ses habitants
- une ou deux mécaniques dominantes
- éléments interdits car appartenant à un autre biome

Éviter de réutiliser sans transformation le même trio de rencontres dans plusieurs biomes. Ne pas considérer un simple changement de nom ou de couleur comme une nouvelle identité.

### 2. Situer le palier

Inventorier tous les donjons actifs des paliers N-1, N et N+1. Comparer les parcours complets, Boss inclus.

Pour un nouveau palier N :

- prendre le donjon le plus difficile du palier N-1 comme plancher à dépasser
- prendre le donjon le plus facile du palier N+1 comme plafond à ne pas atteindre
- conserver une marge nette entre les paliers
- refuser une création dont la position reste ambiguë après comparaison

Évaluer au minimum ces axes :

- nombre et ordre des rencontres
- PV, Attaque, Armure et Initiative
- Ressources de base et nombre d'actions de l'IA
- efficacité, régularité et synergies des vingt cartes
- pression des Statuts et du contrôle
- puissance réelle du passif
- capacité de défense, de soin ou de drain
- létalité et endurance du Boss

Pour passer au palier supérieur, augmenter au moins deux axes indépendants. Ne pas compenser un Boss plus faible par une longue succession de combats répétitifs.

### 3. Construire la courbe de rencontres

Organiser le parcours ainsi :

1. introduire la mécanique principale avec une rencontre lisible
2. la combiner avec une seconde pression ou une contrainte de tempo
3. la faire maîtriser par le Boss, puis ajouter son propre retournement

Varier les rôles au sein du biome sans casser sa cohérence. Éviter que deux ennemis successifs possèdent le même passif, le même deck ou le même plan de jeu.

Avant de créer une rencontre, inventorier tous les `monster_id` déjà présents dans `data/dungeons.json`. Créer un nouveau monstre et son illustration si aucun ennemi libre ne convient au biome. Pour les paliers 1 à 3, fournir deux rencontres normales et un Boss ; pour les paliers 4 à 6, quatre rencontres normales et un Boss ; pour les paliers 7 et 8, cinq rencontres normales et un Boss ; pour le palier 9, six rencontres normales et un Boss.

### 4. Concevoir chaque ennemi comme un paquet indivisible

Équilibrer ensemble :

- statistiques de `data/monsters.json`
- passif réellement implémenté
- `deck_id` référençant un deck de vingt cartes
- profil `role_id`
- `base_resources` éventuelles
- place dans le parcours

Faire apparaître le rôle dans la composition du deck, pas uniquement dans les pondérations du profil. Conserver une condition de victoire : tout ennemi doit pouvoir infliger des blessures et conclure le combat.

### 5. Encadrer strictement les soins

Utiliser les rôles existants `clerc` et `necromancien`. Ne pas créer de doublon orthographique ou fonctionnel.

#### Clerc

- Réserver au Clerc les cartes de soin direct et les passifs qui rendent directement des PV.
- Consacrer environ 30 à 45 % des vingt cartes au soin ou au soutien défensif avec soin.
- Conserver une majorité de cartes offensives, de châtiments ou de conclusions.
- Faire prioriser le soin lorsque l'ennemi est blessé, puis l'offensive lorsqu'il est en bonne santé.
- Éviter les boucles de soin capables de rendre le combat interminable.

#### Nécromancien

- Utiliser uniquement du drain : placer des blessures puis un soin dans la même carte.
- Interdire les cartes de soin pur et les passifs de régénération gratuite.
- Garder le soin nettement inférieur aux blessures infligées.
- Faire du drain l'identité principale du deck sans transformer le Nécromancien en Clerc.
- Conserver des cartes de préparation et de conclusion ne soignant pas.

#### Autres rôles

- Interdire tout effet `soin`, toute régénération et tout drain.
- Remplacer les anciens soins par de la Garde, du contrôle, une préparation offensive ou une carte propre au rôle.
- Lorsqu'un donjon existant est modifié, auditer tous ses ennemis et corriger les exceptions incluses dans ce donjon au lieu de les recopier.

### 6. Prouver la progression de difficulté

Effectuer d'abord une comparaison statique par axe. Si un banc de simulation est disponible, utiliser ensuite les mêmes decks joueurs, états initiaux et graines aléatoires pour tous les donjons comparés.

- Tester au moins 30 parties par donjon et par deck de référence.
- Exiger que le taux de victoire du joueur diminue en montant de palier.
- Viser au moins 10 points d'écart entre le donjon le plus difficile du palier N et le plus facile du palier N+1.
- Contrôler aussi les PV restants, la durée et les causes de défaite afin de détecter une difficulté artificielle ou trop aléatoire.

En l'absence de simulation, ne pas prétendre que l'équilibrage est prouvé. Fournir la matrice comparative, appliquer une marge conservatrice et signaler la validation empirique restante.

## Intégration des données

Respecter la structure actuelle de `data/dungeons.json` :

```json
{
  "id": "dungeon_example",
  "nom": "Nom affiché",
  "illustration": "res://assets/backgrounds/bg_dungeon_example.jpg",
  "description": "Promesse mécanique concise.",
  "tags": ["biome"],
  "type": "Donjon",
  "locked": false,
  "difficulty": 2,
  "encounters": [
    {
      "monster_id": "monster_example",
      "reward": 0,
      "text": "Introduction narrative de la rencontre."
    }
  ],
  "boss_id": "monster_example_boss"
}
```

Réutiliser uniquement des identifiants existants ou créer dans la même modification toutes les dépendances manquantes : monstre, cartes ennemies, deck et rôle.

## Validation obligatoire

Avant de valider :

- vérifier l'unicité et la résolution de chaque identifiant
- vérifier qu'aucun `monster_id` n'est répété dans un donjon ni partagé entre deux donjons, Boss et donjons verrouillés compris
- vérifier que chaque donjon jouable fournit assez de rencontres uniques pour tous ses sous-sols sans recyclage par modulo
- vérifier les tags du biome sur le donjon, les monstres et le Boss
- vérifier les vingt cartes de chaque deck
- vérifier l'existence de chaque carte, Statut et `role_id` référencé
- vérifier que le passif est réellement exécuté
- vérifier la variété des plans de jeu entre les rencontres
- vérifier la politique Clerc/Nécromancien pour chaque effet de soin
- comparer le donjon à tous ceux des paliers adjacents
- mettre à jour les assertions de catalogue lors de l'ajout de contenu
- exécuter `scenes/tests/TestEnemyCardAi.tscn`
- exécuter `scenes/tests/TestBoosterSpellPool.tscn` si la structure des paliers change

Ajouter des tests ciblés pour toute nouvelle mécanique, tout nouveau rôle ou tout nouveau passif.

## Compte rendu attendu

Présenter dans cet ordre :

1. contrat du biome
2. positionnement du palier et comparaisons
3. ordre des rencontres
4. paquet complet de chaque ennemi et du Boss
5. audit des soins et du drain
6. fichiers modifiés
7. validations exécutées et limites restantes
