---
name: design-permanent-card
description: Concevoir ou auditer une Arme, une Armure ou un Talisman Ashen Realms. Utiliser pour créer, modifier, équilibrer ou valider une carte Permanente.
---

# Concevoir un Permanent

Lire obligatoirement :

- `ai/skills/core-rules/SKILL.md`
- `ai/skills/write-card-text/SKILL.md`
- `data/card_schema.json`
- `data/statuses.json` si le Permanent utilise un Statut

Après avoir défini le coût, la valeur de ressource et les effets, utiliser `ai/skills/balance-card/SKILL.md` pour attribuer ou vérifier la rareté.

Un Permanent doit continuer à produire de la valeur après son entrée en jeu. S'il ne produit qu'un effet immédiat, le concevoir comme un Sort.

## Arme

Renforcer principalement l'offensive :

- ATQ ou INIT
- blessures infligées
- Brûlure, Poison, Saignement, Fragilité ou Gel appliqués à l'adversaire
- déclencheurs liés aux attaques ou aux blessures infligées

Éviter les bonus dominants de DEF, PV ou Garde.

## Armure

Renforcer principalement la défense :

- DEF ou PV
- Garde ou Égide
- réduction ou réaction aux blessures subies
- déclencheurs défensifs

Éviter les bonus offensifs dominants et les Statuts offensifs comme fonction principale.

## Talisman

Créer des synergies ou modifier durablement une règle :

- interactions avec les Sorts, Statuts, Ressources ou Permanents
- modification de coûts
- bonus statistiques secondaires
- déclencheurs conditionnels

Un Talisman peut avoir un effet d'entrée en jeu, mais doit conserver un effet persistant utile.

## Pioche

- Interdire toute pioche répétable
- Autoriser au maximum `Pioche 1 carte` comme effet ponctuel d'entrée en jeu
- Ne jamais contourner la main maximale de 5 cartes

## Rédaction

- Bonus statique : `+3 ATQ`
- Plusieurs bonus : `+2 DEF, +5 PV`
- Déclencheur : `Au début de votre tour, octroie Garde 2`
- Aucun point final
- Aucun Statut absent de `data/statuses.json`
- Gel ne possède jamais de valeur

## Validation

- identité immédiatement reconnaissable
- utilité persistante réelle
- emplacement compatible avec le type
- coût et valeur de ressource présents
- rareté justifiée par le paquet coût, effet et valeur de ressource
- aucun moteur de pioche répétable
- texte conforme à `write-card-text`
