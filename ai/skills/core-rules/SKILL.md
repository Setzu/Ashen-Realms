---
name: core-rules
description: Règles canoniques d'Ashen Realms pour les cartes, les decks, les ressources, la main et les types. Utiliser avant toute création, modification, validation ou implémentation liée aux cartes et aux combats.
---

# Règles fondamentales d'Ashen Realms

Traiter ce document comme la source canonique des règles de cartes. En cas de conflit, appliquer cet ordre de priorité :

1. `data/card_schema.json` pour la structure des données
2. `data/statuses.json` pour les Statuts existants et leur fonctionnement
3. ce SKILL pour les règles générales
4. `ai/skills/write-card-text/SKILL.md` pour la rédaction
5. le SKILL de conception correspondant au type de carte

Ne jamais réintroduire une mécanique absente de ces sources sans validation explicite de l'utilisateur.

## Vocabulaire interne et affichage

- Utiliser l'anglais pour les clés et valeurs techniques : `rarity`, `common`, `uncommon`, `rare`, `legendary`, `primordial`
- Afficher leurs traductions françaises en jeu et sur les images : Commune, Peu commune, Rare, Légendaire, Primordiale

## Types de cartes

Les seuls types de cartes à collectionner sont :

- `Heros`
- `Sort`
- `Arme`
- `Armure`
- `Talisman`

Un Monstre et un Donjon sont des contenus de jeu, pas des types de cartes à collectionner.

### Héros

- Définit les statistiques et le passif du joueur
- Ne possède ni coût ni valeur de ressource
- Ne rejoint ni la main ni le deck de vingt cartes
- Ne peut pas être joué, défaussé ou retiré du champ de bataille

### Sort

- Produit des effets immédiats
- Est défaussé après sa résolution
- Ne crée ni bonus permanent ni déclencheur durable

### Permanent

Les Armes, Armures et Talismans sont des Permanents.

- Une Arme occupe l'emplacement Arme
- Une Armure occupe l'emplacement Armure
- Un Talisman occupe l'un des trois emplacements Talisman
- Un Permanent reste actif jusqu'à son remplacement ou son retrait

## Deck

Un deck jouable contient exactement :

- 1 Héros
- 20 autres cartes

Le Héros est placé directement sur le champ de bataille. Les vingt autres cartes forment la pioche.

## Coût et valeur de ressource

Toute carte non-Héros possède obligatoirement :

- `cout` : Ressources nécessaires pour la jouer
- `valeur_de_ressource` : Ressources gagnées en la défaussant

À son tour, le joueur choisit entre :

- jouer une carte en payant son coût
- défausser une carte pour gagner sa valeur de ressource

Défausser une carte pour ses Ressources ne résout jamais ses effets.

## Raretés

Utiliser les raretés techniques `common`, `uncommon`, `rare`, `legendary` et `primordial`.

- La rareté évalue le paquet complet : coût, effet, valeur de ressource, polyvalence et synergies
- Une rareté supérieure ne doit pas rendre une carte strictement meilleure
- Pour une carte non-Héros, utiliser par défaut 1 Ressource en Commune, 2 en Peu commune, 3 en Rare et 4 en Légendaire
- Toute exception à cette progression doit être justifiée par l'équilibrage global
- La rareté Primordiale est exclusivement réservée aux Héros
- Un Héros Primordial ne possède toujours ni coût ni valeur de ressource

Utiliser `ai/skills/balance-card/references/rarity-model.md` pour attribuer ou contrôler une rareté.

## Main et pioche

- La main contient au maximum 5 cartes
- Aucun effet ne permet de dépasser cette limite
- Un effet ponctuel ne fait jamais piocher plus de 1 carte
- Aucun Permanent ne génère de pioche répétable

## Rôles des ennemis et boss

Les rôles ennemis sont définis par un profil dans `data/roles.json` et concrétisés par un deck de vingt cartes dans un fichier `data/decks/*.json`.

- `corrupteur` : la grande majorité de son deck applique un ou plusieurs Statuts ; il conserve quelques cartes offensives pour conclure
- `clerc` : privilégie les soins lorsqu'il est blessé, mais doit disposer d'attaques et de cartes de conclusion pour pouvoir gagner
- `necromancien` : joue principalement des cartes de drain qui infligent des blessures puis le soignent

Un rôle ne doit jamais reposer uniquement sur les pondérations de l'IA : la composition du deck doit rendre son identité immédiatement observable en combat.

## Résolution

- Résoudre les effets dans l'ordre où ils sont écrits et stockés
- Les effets d'un Sort sont immédiats
- Les effets persistants et déclenchés appartiennent aux Permanents ou aux passifs
- Utiliser uniquement les Statuts déclarés dans `data/statuses.json`
- Gel est binaire et ne possède jamais de valeur

## Contrôle obligatoire

Avant toute validation :

- vérifier la conformité à `data/card_schema.json`
- vérifier les identifiants de Statuts dans `data/statuses.json`
- vérifier les clés et raretés techniques en anglais
- vérifier qu'une carte Primordiale est un Héros
- vérifier la présence de `cout` et `valeur_de_ressource` pour toute carte non-Héros
- vérifier la limite de 5 cartes en main
