---
name: design-card
description: Générer une ou plusieurs nouvelles cartes Ashen Realms équilibrées, variées et compatibles avec les règles du jeu. Utiliser quand l’utilisateur demande de créer des cartes, en particulier en génération de masse.
---

# Générer des cartes Ashen Realms

Créer des cartes uniquement si la demande l’implique clairement.

Cette skill doit fonctionner aussi bien pour une carte unique que pour une génération de masse, par exemple :

```text
Génère 20 nouvelles cartes de type Sort.
```

Dans ce cas, produire 20 cartes réellement différentes, pas 20 variantes numériques d’effets existants.

---

## Sources à lire

Toujours consulter :

- `ai/skills/core-rules/SKILL.md`
- `ai/skills/write-card-text/SKILL.md`
- `data/card_schema.json`
- `data/cards.json`
- `references/rarity-model.md`

Selon le cas :

- `ai/skills/design-spell-card/SKILL.md` pour les Sorts
- `ai/skills/design-permanent-card/SKILL.md` pour Armes, Armures, Talismans
- `data/statuses.json` si la carte utilise un Statut
- `ai/skills/balance-card/SKILL.md` pour contrôler l’équilibrage final

---

## Identité du jeu

Chaque carte doit préserver le dilemme central d’Ashen Realms :

> Jouer la carte pour son effet ou la défausser pour ses ressources.

Règles majeures :

- Plus une carte est puissante jouée, moins elle doit être généreuse défaussée.
- Plus une carte donne beaucoup de ressources, plus son effet joué doit être modeste, situationnel ou défensif.
- Éviter les cartes excellentes à la fois jouées et défaussées.
- Ne pas créer de “terrain déguisé” : aucune carte ne doit exister seulement pour produire des ressources.
- La valeur de ressource n’est pas automatiquement proportionnelle au coût.

Barème de départ :

| Coût | Ressource conseillée |
|---:|---:|
| 1 | 1 |
| 2 | 1 ou 2 |
| 3 | 1 ou 2 |
| 4 | 1 ou 2 |
| 5 | 1 ou 2 |
| 6+ | 2 ou 3 maximum, rarement plus |

Les grosses cartes puissantes ne doivent presque jamais financer seules une autre grosse carte.

---

## Fraîcheur et variété

Avant de proposer une carte, comparer avec `data/cards.json`.

Refuser ou modifier toute carte qui ressemble trop à une carte existante.

Une nouvelle carte ne doit pas être simplement :

```text
Même effet qu’une carte existante
+1 dégât
+1 coût
rareté supérieure
```

Chaque carte doit apporter au moins une forme de fraîcheur :

- nouvelle condition ;
- nouvelle synergie ;
- nouveau timing ;
- interaction avec un Statut ;
- interaction avec équipement ;
- choix tactique ;
- effet défensif original ;
- effet risqué mais puissant ;
- rôle utile dans un archétype précis.

---

## Génération de masse

Si plusieurs cartes sont demandées :

1. Définir une répartition de rôles avant de générer.
2. Éviter les doublons mécaniques.
3. Varier les coûts, raretés, thèmes et usages.
4. Ne pas produire plus de 2 ou 3 cartes reposant sur exactement le même principe.
5. Inclure des cartes simples, des cartes synergiques et quelques cartes plus originales.
6. Garder les textes courts et faciles à comprendre.
7. Vérifier que chaque carte a une raison d’exister dans un deck.

Exemple de rôles pour 20 Sorts :

- dégâts directs ;
- dégâts + Statut ;
- Garde ou soin ;
- anti-Garde ;
- anti-Statut ;
- pioche limitée ;
- contrôle du tour ;
- interaction avec ATQ ;
- interaction avec DEF ;
- interaction avec Poison ;
- interaction avec Saignement ;
- interaction avec Brûlure ;
- interaction avec Fragilité ;
- carte risquée ;
- carte de tempo ;
- finisher ;
- carte de survie de donjon ;
- carte utile contre boss ;
- carte utile contre ennemis rapides ;
- carte rare à effet structurant.

---

## Statuts

Utiliser uniquement les Statuts présents dans `data/statuses.json`.

Rappels importants :

- Poison inflige des blessures de Statut au début du tour.
- Saignement inflige des blessures de Statut à chaque carte jouée.
- Les blessures de Statut ignorent l’ATQ et la DEF.
- Garde absorbe des blessures.
- Gel empêche la prochaine attaque automatique et augmente le coût de la prochaine carte.
- Brûlure réduit l’ATQ.
- Fragilité augmente les blessures reçues.
- Égide empêche l’application d’un Statut ennemi.

Ne jamais inventer un nouveau Statut sans demande explicite.

---

## Équilibrage rapide

Repères simples :

- Coût 1 : environ 5 blessures, 6 PV soignés ou Garde 3.
- Ajouter un second effet réduit la valeur brute de chaque effet.
- La pioche, les ressources et les réductions de coût sont dangereuses : rester très prudent.
- Un effet permanent vaut plus qu’un effet ponctuel identique.
- Les blessures directes sont modifiées par ATQ et DEF.
- Les blessures de Statut ne sont pas modifiées par ATQ et DEF.

À vérifier pour chaque carte :

- Est-elle strictement meilleure qu’une carte existante ?
- Son meilleur usage est-il trop évident ?
- Peut-elle créer une boucle de pioche, ressources ou réduction de coût ?
- Sa valeur de ressource rend-elle les grosses cartes trop faciles à enchaîner ?
- A-t-elle une vraie raison d’exister ?

---

## Rareté

Appliquer `references/rarity-model.md`.

Ne pas augmenter la rareté uniquement parce que la carte coûte cher ou inflige beaucoup de blessures.

Une rareté supérieure doit refléter plutôt :

- flexibilité ;
- synergie structurante ;
- originalité ;
- rentabilité exceptionnelle ;
- effet difficile à remplacer ;
- impact sur un archétype.

Raretés techniques autorisées :

- `common`
- `uncommon`
- `rare`
- `legendary`
- `primordial`

Réserver `primordial` aux Héros ou aux cas explicitement autorisés.

---

## Format court recommandé

Pour chaque carte :

```md
## Nom de la carte

- **Type :** Sort / Arme / Armure / Talisman
- **Rareté :** `common` / `uncommon` / `rare` / `legendary`
- **Coût :** X
- **Ressource :** X
- **Effet :** ...
- **Rôle :** ...
- **Pourquoi elle existe :** ...
- **Point de vigilance :** ...
```

Si l’utilisateur demande un format prêt à intégrer, fournir aussi le JSON compatible avec `data/card_schema.json`.

---

## Interdictions

Ne pas générer :

- de carte sans coût ;
- de carte sans valeur de ressource ;
- de Statut inexistant ;
- de pioche supérieure à 1 sans justification forte ;
- de réduction de coût répétable sans limite claire ;
- de carte uniquement faite pour être défaussée ;
- de clone ou upgrade paresseux d’une carte existante ;
- de carte strictement meilleure qu’une carte proche ;
- de carte qui supprime la faiblesse principale d’un archétype sans compensation.

---

## Verdict final

Terminer par un verdict global :

- **Validée**
- **Validée avec réserve**
- **À ajuster**
- **Refusée**

Pour une génération de masse, ajouter aussi :

```md
## Contrôle de variété

- Nombre de cartes générées : ...
- Rôles couverts : ...
- Risques principaux : ...
- Cartes à tester en priorité : ...
```
