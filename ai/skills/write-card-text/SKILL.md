---
name: write-card-text
description: Rédiger, corriger et normaliser les noms, descriptions, effets et passifs des cartes Ashen Realms. Utiliser dès qu'un texte de carte est créé, reformulé ou audité.
---

# Rédaction des cartes Ashen Realms

Modifier uniquement la formulation. Ne pas changer les valeurs, coûts, cibles techniques ou mécaniques sans demande explicite.

Lire avant rédaction :

- `ai/skills/core-rules/SKILL.md`
- `data/statuses.json` si un Statut est mentionné
- le SKILL de conception correspondant au type de carte

## Règles absolues

- Toujours mettre les caractères accentués même en majuscule
- Ne jamais terminer un texte de carte par un point
- Ne jamais séparer deux effets par un point
- Séparer les effets successifs par une virgule
- Ne pas employer « puis » lorsque l'ordre est déjà celui de la lecture
- Ne pas préciser la cible évidente
- Ne jamais inventer un Statut absent de `data/statuses.json`
- Ne jamais écrire de valeur après Gel
- Réserver `Retire` à un Statut retiré au lanceur ou à son Héros
- Réserver `Dissipe` à un Statut retiré à l'adversaire

Correct :

- `Inflige 5 blessures`
- `Inflige 3 blessures, applique Saignement 1`
- `Applique Gel, pioche 1 carte`
- `Soigne 5 PV, octroie Égide 1`
- `Retire Poison, soigne 3 PV`
- `Dissipe Garde, inflige 6 blessures`

Incorrect :

- `Inflige 5 blessures.`
- `Inflige 3 blessures à l'ennemi`
- `Inflige 3 blessures. Puis applique Saignement 1.`
- `Retire Garde` lorsque la cible technique est l'adversaire

## Cibles implicites

Omettre la cible lorsqu'elle est évidente :

- `Inflige` et `Applique` visent l'adversaire par défaut
- `Soigne`, `Octroie` et `Pioche` concernent le joueur ou son Héros par défaut
- `Retire` concerne le lanceur ou son Héros par défaut
- `Dissipe` concerne l'adversaire par défaut
- les bonus de statistiques d'un Permanent concernent son porteur

Préciser une cible uniquement lorsqu'une ambiguïté réelle existe, par exemple si un effet peut viser plusieurs personnages ou Permanents.

## Verbes canoniques

- Dégâts : `Inflige X blessures`
- Soin : `Soigne X PV`
- Pioche : `Pioche 1 carte`
- Ressources : `Gagne X Ressources`
- Statut offensif : `Applique Statut X`
- Statut défensif : `Octroie Statut X`
- Purification du lanceur : `Retire Statut`
- Dissipation chez l'adversaire : `Dissipe Statut`

Ne pas employer `Réinitialise la Défense à 0` comme substitut à la suppression de Garde. Écrire `Dissipe Garde` lorsque l'effet technique retire le Statut Garde à l'adversaire.

Respecter la casse officielle des caractéristiques : `PV`, `ATQ`, `DEF`, `INIT`, `Ressources`, `Défense`.

## Statuts actuels

La liste canonique reste `data/statuses.json`. Au moment de cette rédaction :

- Garde : `Octroie Garde X`
- Gel : `Applique Gel`
- Brûlure : `Applique Brûlure X`
- Poison : `Applique Poison X`
- Saignement : `Applique Saignement X`
- Fragilité : `Applique Fragilité X`
- Égide : `Octroie Égide X`

## Permanents

Écrire les bonus statiques sous une forme compacte :

- `+3 ATQ`
- `+2 DEF, +5 PV`

Écrire les déclencheurs avec une condition claire :

- `Au début de votre tour, octroie Garde 2`
- `Lorsque vous infligez des blessures, applique Saignement 1`

## Passifs et textes longs

- Conserver une seule phrase logique sans point final
- Utiliser les virgules seulement lorsque la lecture reste naturelle
- Ne pas sacrifier la clarté pour supprimer une cible réellement nécessaire

## Contrôle final

- aucun point final ou séparateur de phrases
- aucune cible évidente explicitée
- aucun `Gel X`
- aucun Statut absent de `data/statuses.json`
- verbes et caractéristiques conformes
- `Retire` associé à une cible alliée et `Dissipe` associé à une cible adverse
- ordre du texte identique à l'ordre de résolution
