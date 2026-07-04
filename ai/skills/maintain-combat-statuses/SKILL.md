---
name: maintain-combat-statuses
description: Ajouter, modifier, diagnostiquer ou tester les Statuts de combat d'Ashen Realms, notamment leurs données JSON, callbacks, règles de cumul, icônes et affichage dans le HUD.
---

# Maintenir les Statuts de combat

Centraliser les comportements dans le système de Statuts existant. Éviter tout traitement spécifique dispersé dans l'interface ou la boucle de combat.

## Sources canoniques

- Données : `data/statuses.json`
- Instance d'exécution : `scripts/combat/StatusEffect.gd`
- Application et callbacks : `scripts/combat/StatusSystem.gd`
- Orchestration du combat : `scripts/RunManager.gd`
- Affichage : `scripts/Main.gd::status_icon_grid` et `scripts/Main.gd::status_icon`
- Typographie : `ai/skills/art-direction/SKILL.md`, avec Crimson Text Regular pour le journal et Alegreya Sans SC Bold pour les valeurs et durées

## Règles

### Gestion `unique`

- Une seule instance par propriétaire
- Une nouvelle application actualise l'instance existante
- Utiliser pour un état non empilable comme Gel, Garde ou Égide

### Gestion `independent`

- Chaque application crée une instance autonome
- Chaque instance conserve sa valeur et sa durée
- Utiliser pour Brûlure, Poison, Saignement et Fragilité

### Valeur

- Respecter `utilise_valeur: false` pour les Statuts binaires
- Gel ne reçoit et n'affiche jamais de valeur
- Ne pas supposer que tous les Statuts ont une valeur visible

### Callbacks

Déclarer les opérations dans `callbacks` et les exécuter via `StatusSystem.dispatch`.

Callbacks actuellement pris en charge :

- `on_apply`
- `on_turn_start`
- `on_before_attack`
- `on_after_attack`
- `on_before_damage_taken`
- `on_after_damage_taken`
- `on_calculate_defense`
- `on_before_status_received`
- `on_turn_end`
- `on_expire`

## Procédure

1. Lire la définition existante dans `data/statuses.json`
2. Vérifier si l'opération nécessaire existe dans `StatusSystem.gd`
3. Ajouter l'opération générique avant d'ajouter un cas particulier
4. Mettre à jour les consommateurs dans `RunManager.gd`
5. Configurer l'icône et `region_icone`
6. Vérifier l'affichage dans `status_icon_grid`
7. Ajouter ou adapter les tests ciblés
8. Valider les JSON puis lancer les tests Godot pertinents en mode headless lorsque l'environnement le permet

## Validation

- aucune logique métier dupliquée dans le HUD
- aucune valeur affichée pour Gel
- comportement `unique` ou `independent` correct
- durée décrémentée au callback prévu
- icône entièrement visible
- valeurs et durées affichées en Alegreya Sans SC Bold, texte du journal en Crimson Text Regular
- JSON parseable
- tests ciblés et démarrage headless sans erreur de parsing
