---
name: generate-card
description: Générer une carte Ashen Realms complète à partir de données JSON, avec mécanique valide, texte normalisé, illustration conforme et PNG final de 687 × 1024. Utiliser pour créer ou régénérer une carte illustrée.
---

# Générer une carte Ashen Realms

Produire une carte conforme aux règles, aux données et à la direction artistique du projet.

## Sources obligatoires

Lire dans cet ordre :

1. `data/card_schema.json`
2. `ai/skills/core-rules/SKILL.md`
3. le SKILL de conception correspondant au type
4. `ai/skills/write-card-text/SKILL.md`
5. `ai/skills/balance-card/SKILL.md`
6. `ai/skills/art-direction/SKILL.md`
7. `data/statuses.json` si un Statut est utilisé

## Données

Utiliser exclusivement les clés et valeurs techniques anglaises prévues par le schéma. Employer le français uniquement pour les textes affichés et intégrés à l'image.

Exemple d'Arme :

```json
{
  "id": "lame_chantante",
  "nom": "Lame Chantante",
  "artwork": "res://assets/illustrations/weapons/common/lame_chantante.png",
  "illustration": "res://assets/cards/weapons/common/lame_chantante.png",
  "rarity": "common",
  "description": "+3 ATQ",
  "cout": 1,
  "valeur_de_ressource": 1,
  "extension": "base",
  "tags": ["arme", "attaque"],
  "type": "Arme",
  "bonus_attaque": 3,
  "bonus_defense": 0,
  "bonus_initiative": 0,
  "bonus_pv": 0,
  "passif": "",
  "effet_special": []
}
```

## Illustration

Suivre `ai/skills/art-direction/SKILL.md` et observer les cartes de `assets/cards/` avant toute génération.

- dark fantasy peinte et stylisée
- volumes lisibles et matières crédibles
- silhouette forte
- éclairage dramatique mais clair
- détails concentrés autour de la focale
- ni photoréalisme, ni anime, ni cartoon comique

Générer l'illustration sans texte, cadre, coût ou symbole d'interface.

## Composition fixe

Sélectionner la frame de Sort selon la rareté dans `assets/cards/frames/spells/` :

- Sort Commune : utiliser obligatoirement `common_frame.png`
- Sort Peu commune : utiliser obligatoirement `uncommon_frame.png`
- Sort Rare : utiliser obligatoirement `rare_frame.png`
- Sort Légendaire : utiliser obligatoirement `legendary_frame.png`

- Dimensions finales obligatoires : 687 × 1024 pixels
- Conserver exactement la géométrie, les bordures et les positions de la frame
- Les frames de Sort mesurent 686 × 1024 : les placer sans étirement sur le canvas de 687 × 1024 et conserver le pixel complémentaire transparent
- Coût de lancement : médaillon violet en haut à gauche
- Valeur obtenue en défaussant : médaillon orange en haut à droite
- Nom : centré dans la zone supérieure, directement sur l'illustration
- Illustration : derrière le nom, de la zone supérieure jusqu'au séparateur central
- Description : centrée dans la pierre sombre de la zone inférieure
- Type affiché en français lorsqu'une zone dédiée existe
- Frame au-dessus de l'illustration dans l'ordre des calques

Appliquer la typographie canonique définie dans `ai/skills/art-direction/SKILL.md` : Cinzel Medium pour le nom et le type, Crimson Text Regular pour la description et les effets, Alegreya Sans SC Bold pour le coût et la valeur de ressource.

Reprendre les contrastes des cartes du deck d'initiation : nom en ivoire rosé chaud avec contour brun-noir, effet en ivoire clair avec contour sombre renforcé. Ne jamais réintroduire de cartouche ou de parchemin clair derrière ces textes.

La rareté est stockée en anglais dans le JSON et affichée en français lorsque la frame la montre.

Conserver la même qualité d'illustration pour toutes les raretés. Seuls la frame, les ornements et les traitements de rareté peuvent varier.

## Texte intégré

- Aucun point final
- Plusieurs effets séparés par une virgule
- Cible évidente omise
- Gel sans valeur
- Statuts limités à `data/statuses.json`

## Export

Le générateur Godot lit les cartes depuis `data/cards.json`, puis sélectionne les `card_ids` déclarés dans `data/boosters.json`.

- `artwork` désigne l'illustration brute, sans texte ni frame, utilisée comme source
- `illustration` désigne le PNG final composé et utilisé en jeu
- chaque carte est enregistrée à son propre chemin `illustration`
- si `illustration` est absent, le générateur utilise `generated/card-previews/` comme dossier de repli
- si `artwork` est absent ou introuvable, la carte est ignorée sans produire de PNG incomplet

Enregistrer selon le type et la rareté technique, par exemple :

- `assets/cards/spells/common/nom_de_carte.png`
- `assets/cards/weapons/common/nom_de_carte.png`
- `assets/cards/armors/common/nom_de_carte.png`
- `assets/cards/talismans/common/nom_de_carte.png`
- `assets/cards/heroes/common/nom_du_heros.png`

Utiliser un nom de fichier anglais ou français normalisé en `snake_case`.

## Contrôle final

- JSON valide selon `data/card_schema.json`
- clés et rareté techniques en anglais
- rareté justifiée selon le modèle de `balance-card`
- aucune carte non-Héros de rareté `primordial`
- frame correspondant au type et à la rareté
- aucun ancien parchemin clair derrière le nom ou l'effet d'un Sort
- coût en haut à gauche
- valeur de ressource en haut à droite
- texte français sans point
- cible évidente omise
- Statuts valides et Gel sans valeur
- PNG de 687 × 1024 parfaitement aligné
- fontes conformes à leur rôle : Cinzel Medium, Crimson Text Regular et Alegreya Sans SC Bold
- cohérence visuelle avec `assets/cards/`
