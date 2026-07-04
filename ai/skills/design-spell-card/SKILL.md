---
name: design-spell-card
description: Concevoir ou auditer les mécaniques d'une carte Sort Ashen Realms. Utiliser pour créer, modifier, équilibrer ou valider un Sort.
---

# Concevoir un Sort

Lire obligatoirement :

- `ai/skills/core-rules/SKILL.md`
- `ai/skills/write-card-text/SKILL.md`
- `data/card_schema.json`
- `data/statuses.json` si le Sort utilise un Statut

Après avoir défini le coût, la valeur de ressource et les effets, utiliser `ai/skills/balance-card/SKILL.md` pour attribuer ou vérifier la rareté.

## Identité

Un Sort produit un ou plusieurs effets immédiats, les résout dans l'ordre écrit et rejoint ensuite la défausse.

Un Sort peut notamment :

- infliger des blessures
- soigner
- appliquer ou octroyer un Statut existant
- retirer un Statut
- faire piocher 1 carte
- générer des Ressources
- réinitialiser une statistique lorsque le moteur le permet

## Interdictions

- Aucun bonus permanent
- Aucun déclencheur commençant par « Lorsque », « Au début » ou « À la fin »
- Aucune modification durable des règles
- Jamais plus de 1 carte piochée par effet
- Aucun dépassement de la main maximale de 5 cartes
- Aucun Statut absent de `data/statuses.json`
- Aucune valeur après Gel
- Aucun point dans le texte final
- Aucune cible évidente dans le texte affiché

## Exemples

- `Inflige 5 blessures`
- `Inflige 3 blessures, applique Brûlure 2`
- `Soigne 4 PV, octroie Garde 2`
- `Applique Gel, pioche 1 carte`
- `Retire Poison, soigne 3 PV`

## Validation

- tous les effets sont immédiats
- l'ordre écrit correspond à l'ordre de résolution
- le JSON respecte `data/card_schema.json`
- le coût et la valeur de ressource sont présents
- la rareté est justifiée par le paquet coût, effet et valeur de ressource
- le texte respecte `write-card-text`
