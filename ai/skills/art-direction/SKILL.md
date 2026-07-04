---
name: art-direction
description: Direction artistique canonique d'Ashen Realms pour les cartes, illustrations, plateaux de combat et interfaces. Utiliser pour créer, choisir ou évaluer tout visuel du projet.
---

# Direction artistique d'Ashen Realms

Utiliser une dark fantasy peinte et stylisée, aux volumes lisibles et aux matières crédibles. Le rendu doit évoquer un jeu vidéo en Stylized PBR plutôt qu'une photographie ou un concept art brut, éviter le plus possible le style Gothique.

## Références internes prioritaires

Observer avant toute création :

- les plateaux dans `assets/backgrounds/combat_boards/`
- les cartes finalisées dans `assets/cards/`
- `ai/skills/generate-card/weapon_exemple.png` pour la composition d'une carte verticale

Ces assets priment sur toute référence externe.

## Principes visuels

- Formes immédiatement lisibles, même lorsque la carte est réduite en jeu
- Silhouettes fortes et focales clairement hiérarchisées
- Volumes légèrement exagérés, sans caricature comique
- Matières peintes et crédibles : pierre, métal, cuir, glace, cendre, bois, boue
- Détails contrôlés : riches autour du sujet, plus calmes dans les zones secondaires
- Éclairage dramatique mais lisible, avec une source principale identifiable
- Profondeur atmosphérique douce et contraste local autour de la focale
- Palette sombre et désaturée, ponctuée d'accents magiques plus lumineux

## À éviter

- Photoréalisme
- Hyperdétail uniforme et bruit visuel
- Anatomie ou textures artificiellement parfaites
- Style anime, chibi ou cartoon comique
- Couleurs saturées sur toute l'image
- Concept art inachevé, croquis ou matte painting trop diffus
- Interface web moderne, aplats propres ou cadres sans matière

## Cartes

- Représenter une action, un personnage ou un objet clairement identifiable
- Réserver de l'espace visuel pour le nom et le texte intégrés à la frame
- Éviter les détails essentiels dans les zones couvertes par les médaillons
- Faire correspondre l'ambiance de l'illustration à la fonction de la carte
- Conserver la même qualité d'illustration pour toutes les raretés
- Réserver les variations de rareté aux frames, ornements et traitements graphiques dédiés

## Typographie canonique

Utiliser exclusivement les fontes du projet selon leur rôle :

- titres, noms de cartes et menus : `assets/fonts/Cinzel/static/Cinzel-Medium.ttf`
- descriptions, textes d'effets, passifs, lore et journal de combat : `assets/fonts/Crimson_Text/CrimsonText-Regular.ttf`
- chiffres, coûts, valeurs de ressource, quantités, statistiques et interface technique : `assets/fonts/Alegreya_Sans_SC/AlegreyaSansSC-Bold.ttf`

Ne pas substituer une autre graisse de Cinzel ou de Crimson Text. Lorsqu'un libellé mélange une information technique et une valeur chiffrée, privilégier Alegreya Sans SC Bold pour garantir la lisibilité.

Toujours utiliser les caractères accentuès même pour les majuscules

## Plateaux de combat

- Utiliser une vue zénithale ou fortement plongeante
- Garder le centre relativement calme pour préserver la lisibilité du combat
- Concentrer décors, débris et végétation vers les bords
- Employer des textures peintes réalistes mais simplifiées

## Validation

Vérifier que le visuel :

- appartient au même univers que les assets internes
- reste compréhensible à petite taille
- n'est ni photoréaliste ni cartoon comique
- possède une focale et une hiérarchie nettes
- conserve un niveau de détail contrôlé
- respecte les trois rôles typographiques canoniques
