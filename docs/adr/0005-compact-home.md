# ADR 0005 — Accueil compact : liste des prières repliable

- **Statut** : Accepté
- **Date** : 2026-12-12
- **Portée** : slice 3 (Accueil) ; `05_UI_UX_DESIGN.md` §2 et §3 ; amende l'ADR 0004 §1 (ordre de l'Accueil)

---

## 1. Contexte

Sur l'émulateur, la recette de la slice 3 fait apparaître deux défauts sur l'Accueil :

- **La ville est mal placée.** Le nom du district est collé au milieu de l'écran au lieu du bord droit. Il est aussi centré en hauteur entre les deux lignes de date.
- **La prochaine prière apparaît deux fois.** La carte « Prochaine prière » l'affiche en grand, puis la liste « Prières du jour » la répète, encadrée en orange.

La liste des 6 prières occupe aussi la moitié de l'écran, si bien que la Qibla et le verset du jour passent sous la ligne de flottaison. L'utilisateur demande un Accueil plus aéré : la prochaine prière d'abord, les autres horaires sur demande.

## 2. Options

| Option | Verdict |
|---|---|
| Carte séparée, repliée sur la seule prochaine prière | Écartée : le doublon reste. |
| Carte séparée, repliée sur une ligne compacte des 6 heures | Écartée : une carte de plus et une ligne trop dense pour `TextScaler` 2,0. |
| **Liste fusionnée dans la carte de la prochaine prière, dépliable au toucher** | **Retenue** : pas de doublon, gain de place maximal. |

## 3. Décision

1. **En-tête** : la ville est collée au bord droit, sur la ligne de la date grégorienne. L'`OfflineBadge` est placé dessous. Un nom long passe à la ligne, sans troncature (A11Y-04).
2. **`NextPrayerCard` dépliable.** La carte contient l'overline, le nom, l'heure, le compte à rebours et une poignée « Toutes les prières ⌄ » (`showAllPrayers`). Toute la carte est la cible tactile. Un toucher déplie les 6 `PrayerRow` dans la carte même. Les statuts restent ceux de `docs/05` (`passed`, `current`, `next`, `upcoming`).
3. **État par défaut** : la liste est repliée à chaque lancement. L'état est conservé tant que le processus vit, mais il n'est jamais persisté : aucun champ Hive n'est ajouté.
4. **Mouvement** : la carte s'agrandit en hauteur, les lignes apparaissent en fondu décalé et le chevron pivote de 180°. Toutes les durées viennent d'`AppMotion`. Si `disableAnimations` est actif, le changement est instantané.
5. **Accessibilité** : la carte est un bouton exposant l'état déplié ou replié. Son libellé est `showAllPrayers` ou `hideAllPrayers`. Le libellé agrégé du compte à rebours ne change pas (A11Y-03).
6. **Ordre de l'Accueil** (remplace l'ADR 0004 §1) : carte de la prochaine prière dépliable, puis bouton Qibla, puis verset du jour.
7. **Traductions** : ajout de `showAllPrayers` et `hideAllPrayers` (TR/EN/FR) ; suppression de `todayPrayers`.

## 4. Conséquences

- `prayer_list_panel.dart` disparaît en tant que section autonome. Ses lignes sont rendues par la carte dépliable.
- Les tests de l'Accueil vérifient :
  - l'ordre des sections ;
  - la liste repliée par défaut ;
  - le dépliage au toucher ;
  - la ville au bord droit ;
  - les thèmes clair et sombre.
- Rien ne change pour le tirer-pour-rafraîchir, les états `Loading`/`Error`, la bannière d'alarmes exactes et le fondu sous l'en-tête.

## 5. Révision 1 (2026-12-12) — retours de l'utilisateur

Constats sur la première version :

- Repliée, la carte ne montrait aucune ligne de prière.
- En thème clair, le fond blanc à 72 % des cartes cassait l'ambiance verte.

Décisions :

1. **Prochaine prière épinglée** : repliée, la carte affiche sous le compte à rebours la `PrayerRow` de la prochaine prière. Après Yatsı, la prochaine prière est l'İmsak du lendemain : c'est alors la prière en cours qui est épinglée, et l'İmsak passé du jour n'est jamais marqué « prochaine ». Au dépliage, les 5 autres lignes apparaissent en cascade dans l'ordre de lecture et se replient dans l'ordre inverse. Un seul contrôleur pilote la cascade et le chevron. La poignée est en bas de la carte.
2. **Cartes en verre (thème clair)** : `surfaceGlassFill` devient un voile vert menthe (`brandGreenLight` 16 % → 7 %), avec une bordure `#0C2A19` à 12 %. L'ombre `shadowCard` claire passe du noir 8 % à `brandGreenDeep` 6 %, car elle transparaît sous le verre et grisait le voile. Cela s'applique à toutes les `GlassCard` du thème clair, pour la cohérence entre écrans.
3. **Mouvement de l'Accueil** (toutes les durées viennent d'`AppMotion` ; tout devient instantané si `disableAnimations`) :
   - entrée des sections : fondu + montée de `entranceRise` ;
   - cartes tactiles : enfoncement `pressScale` sous le doigt (`PressableScale`) ;
   - changement de prochaine prière : fondu + zoom du nom et de l'heure ;
   - compte à rebours : seuls les chiffres qui changent défilent (`RollingDigits`, réduits plutôt que de déborder) ;
   - statut d'une `PrayerRow` : couleur, bordure et opacité animées ;
   - bannière d'alarmes exactes et `OfflineBadge` : apparition et disparition en douceur.

## 6. Révision 2 (2026-12-12) — pas de répétition, carte transparente

Constats sur la révision 1 :

- La ligne épinglée répétait en petit la prière déjà affichée en grand.
- La carte des heures gardait un fond clair qui cassait le fond vert.

Décisions (elles remplacent §5.1) :

1. **Repliée**, la carte affiche sous le compte à rebours la prière **qui suit** la prochaine, prise sur la vraie chronologie (`nextPrayer(days, next.scheduledAt)`). Exemples : İmsak en grand → Güneş ; Yatsı en grand → İmsak du lendemain. Cette ligne a le statut `upcoming`, sans bordure : l'orange reste réservé à la prochaine prière. Quand elle tombe le lendemain, son nom est suffixé « Yarın / Tomorrow / Demain » (clé `prayerTomorrow`).
2. **Dépliée** : la ligne « suivante » se replie et s'efface, et les 6 prières du jour apparaissent en cascade avec leurs statuts habituels (la prochaine garde sa bordure).
3. **Carte des heures transparente** : aucun remplissage, aucun flou, aucune ombre ; seul reste un contour fin `surfaceGlassBorder`, qui signale la zone tactile. L'enfoncement et l'ondulation au toucher sont conservés. Les cartes Qibla et Verset gardent le verre.
