# Architecture des cartes

Ce document décrit l'architecture actuelle des cartes d'Ashen Realms.

## Source de vérité

- Les données jouables sont déclarées dans `data/cards.json`.
- Leur structure de référence est `data/card_schema.json`.
- Les visuels complets sont référencés par le champ `illustration`.
- L'interface partagée affiche les cartes via `scripts/ui/AshenUi.gd`.
- Il n'existe pas de renderer de carte autonome ni de scène de test dédiée.

## Raretés

Les identifiants internes sont exclusivement en anglais :

- `common`
- `uncommon`
- `rare`
- `legendary`
- `primordial`

Les libellés français (`Commune`, `Peu Commune`, `Rare`, `Légendaire`, `Primordiale`) sont produits uniquement par l'interface. Les fichiers JSON, clés de taux, comparaisons de code et noms de dossiers ne doivent jamais employer les libellés français.

## Champs minimaux

Une carte doit fournir au minimum :

- `id`
- `nom`
- `illustration`
- `rarity`
- `type`
- `description`
- `cout`
- `valeur_de_ressource`

Les champs spécialisés dépendent du type de carte et sont détaillés dans `data/card_schema.json`.

## Illustrations

Quand `illustration` référence un asset existant, cet asset est affiché directement comme visuel de carte. Il doit donc être prêt à l'emploi, lisible au format portrait et cohérent avec la direction artistique du jeu.

Quand aucune illustration n'est disponible, `AshenUi.render_full_card` construit un panneau de remplacement avec le nom, la rareté traduite et la description. Ce fallback doit rester fonctionnel afin que les cartes en cours de conception demeurent utilisables.

## Règles d'intégration

- Utiliser un `id` unique et stable.
- Employer uniquement une valeur de `rarity` anglaise autorisée.
- Référencer uniquement des statuts déclarés dans `data/statuses.json`.
- Ne pas réintroduire de logique de rendu propre à une carte.
- Centraliser les couleurs et traductions de rareté dans `AshenUi`.
