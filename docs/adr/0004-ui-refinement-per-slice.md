# ADR 0004 — Raffinement de l'interface intégré aux slices

- **Statut** : Accepté
- **Date** : 2026-12-12
- **Portée** : slices 3 à 11 ; `05_UI_UX_DESIGN.md` §2 et §3

---

## 1. Contexte

Après la slice 2, un état des lieux visuel des 14 écrans (émulateur Pixel 8, thème sombre, langue anglaise, build de la branche `refactor/slice-2-design-system`) a relevé des incohérences entre écrans. Sur 40 points d'heuristiques, l'interface en obtient 25.

Les principaux constats :
- **Boutons mal placés** : les boutons A+ / A− du lecteur de sourate flottent sur le texte des versets.
- **Ordre de l'Accueil** : la liste des 6 prières, information principale, est sous la ligne de flottaison, après la Qibla et le verset du jour. Son titre « Autres prières » contient aussi la prochaine prière.
- **En-têtes** : 5 styles différents d'un écran à l'autre.
- **Couleurs** : une couleur différente par section dans les Réglages.
- **Calendrier** : le même orange marque le vendredi et aujourd'hui.
- **Textes** :
  - numéros de notes collés aux mots dans les traductions du Coran (« tongues1 ») ;
  - texte justifié dans les hadiths ;
  - emojis à la place d'icônes dans la fiche du jour du calendrier ;
  - chaînes non localisées (« ayet »).
- **Mouvement** : durées d'animation écrites en dur hors de `AppMotion`.

L'utilisateur veut raffiner l'interface écran par écran, en harmonisant animations et placement des boutons. Les écrans concernés sont justement migrés par les slices 3 à 11.

## 2. Options

| Option | Verdict |
| :--- | :--- |
| **A. Intégrer le raffinement à la slice qui migre chaque écran.** | ✅ **Retenu** : chaque écran n'est retouché qu'une fois, spec et tests restent synchrones. |
| B. Passe UI dédiée avant la slice 3. | ❌ Retouche des fichiers de 900 à 1 300 lignes que leur slice découpe ensuite ; double travail. |
| C. Corriger seulement les défauts majeurs maintenant. | ❌ Ne règle pas l'harmonisation demandée. |

## 3. Décision

1. **Ordre de l'Accueil** : prochaine prière, liste des 6 prières (titre « Prières du jour », nouvelle clé `todayPrayers`), bouton Qibla, verset du jour. `05` §3 `PrayerHome` est mis à jour.
2. **En-tête unique `AppTopBar`** (`core/widgets/`) :
   - deux variantes : `AppTopBar.tab` (grand titre `headline` à gauche, actions à droite) et `AppTopBar.page` (retour, titre `title` à gauche, sous-titre optionnel, actions à droite) ;
   - le bouton retour porte un `tooltip` localisé (`MaterialLocalizations.backButtonTooltip`).
   - Il est créé à la slice 6, dans un fichier qui ne dépasse pas 300 lignes. Chaque écran l'adopte au moment de sa migration.
3. **Placement des actions** :
   - lecteur de sourate : réglage de la taille du texte dans la barre du haut (bouton « Aa » qui ouvre un sheet A− / A+), jamais par-dessus le contenu ; bouton récitateur avec icône de voix et `tooltip`, pas de micro ;
   - liste audio : une action principale par ligne (lecture), le téléchargement passe en icône d'état secondaire ;
   - téléchargements : barre d'action toujours visible.
4. **Couleur** : le vert de la marque sert à la structure, l'orange `accentNext` au « maintenant » (prochaine prière, aujourd'hui). Conséquences :
   - les en-têtes de section des Réglages et les interrupteurs utilisent la couleur d'accent du thème ;
   - les couleurs par prière (§1.3) restent limitées aux pastilles d'icône ;
   - le vendredi est mis en avant dans le calendrier par la graisse et `accentPositive`, pas par l'orange.
5. **Contenu** :
   - les notes de traduction (`<sup>…</sup>`) sont retirées avec leur contenu ;
   - les textes de hadith sont alignés à gauche ;
   - la fiche du jour du calendrier utilise les icônes Material des prières ;
   - toute chaîne visible passe par les ARB.
6. **Mouvement** : toute durée et toute courbe viennent de `AppMotion` ; chaque animation respecte `MediaQuery.disableAnimationsOf` (`05` §1.9, A11Y-07). La transition de page reste `AppPageTransitionsBuilder`.
7. **Qibla** : un écran d'explication précède la demande de permission de position ; le statut « Tournez votre téléphone » est un badge, pas un bouton.
8. **Recette** : chaque slice qui migre un écran fait une capture de cet écran sur émulateur, en clair et en sombre, et vérifie les constatations qui le concernent (liste dans `07`).

## 4. Conséquences

- Aucun changement de données, de clés Hive, de canaux ni de notifications.
- Nouvelles clés ARB ×3 : `todayPrayers`, `versesCount` (pluriel), `textSize`, `reciter`, `qiblaPermissionRationale` et `qiblaPermissionContinue`. Chacune est ajoutée par la slice qui l'utilise.
- La slice 3 change l'ordre de l'Accueil : c'est un changement visible assumé (INV-12 : comportement documenté mis à jour par cet ADR).
- Le badge « Tournez votre téléphone » et la mise en avant du vendredi changent d'apparence à la slice 11 ; le splash natif est corrigé à la slice 5.
