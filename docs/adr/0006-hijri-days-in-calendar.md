# ADR 0006 — Date hégirienne sous chaque jour du calendrier

- **Statut** : Accepté
- **Date** : 2026-12-12
- **Portée** : PRD M7 et §5.15 ; `05_UI_UX_DESIGN.md` §3 `Calendar` ; slice 11.1

---

## 1. Contexte

Le calendrier mensuel (PRD M7) ne montre que la date grégorienne. Pour voir la date hégirienne, il faut ouvrir la fiche d'un jour, et seulement pour un jour dont les horaires sont chargés. L'utilisateur demande la date hégirienne en petit sous le numéro de chaque jour.

Deux sources existent :

- **Diyanet** (`dateHijri`, par exemple « 3 Recep 1448 ») : c'est la date officielle, mais seulement pour les jours chargés, c'est-à-dire le mois en cours et parfois le 1ᵉʳ du mois suivant.
- **L'algorithme tabulaire** (PRD §5.5) : il couvre toutes les dates, avec une précision de ± 1 jour. Il peut donc contredire Diyanet d'un jour.

## 2. Options

| Question | Option | Verdict |
|---|---|---|
| Affichage | Numéro seul | Écartée : on ne voit pas où commence un mois hégirien. |
| Affichage | Numéro et mois abrégé dans chaque case | Écartée : trop chargé dans des cases d'environ 55 px. |
| Affichage | **Numéro dans chaque case, mois abrégé le 1ᵉʳ du mois hégirien, mois couverts dans l'en-tête** | **Retenue.** |
| Source | Calcul tabulaire seul | Écartée : peut contredire d'un jour la date Diyanet de l'Accueil et de la fiche. |
| Source | **Diyanet pour les jours chargés, calcul tabulaire recalé sur l'écart observé avec Diyanet** | **Retenue** : suite continue, sans saut ni doublon, identique à Diyanet là où elle est connue. |

## 3. Décision

1. **Case du jour.** Le numéro grégorien reste en haut. Dessous, en `caption`, vient le jour hégirien (`textMuted`). Le 1ᵉʳ jour d'un mois hégirien affiche aussi le nom abrégé du mois, en `accentPositive`. L'anneau d'aujourd'hui entoure les deux lignes. Un jour sans horaires chargés reste inerte (PRD M7.2) mais affiche quand même sa date hégirienne.
2. **En-tête.** Sous « Décembre 2026 », une ligne `caption` donne le ou les mois hégiriens couverts (« Cemaziyelahir – Recep 1448 », ou « Zilhicce 1447 – Muharrem 1448 » quand l'année change).
3. **Source (PRD §5.15).**
   - Jour chargé dont la `dateHijri` se lit : la date Diyanet.
   - Autre jour : `tabulaire(jour + k)`. `k` ∈ [−2, 2] est le décalage qui fait coïncider le calcul et Diyanet sur le jour chargé lisible le plus proche, à 45 jours au plus.
   - Sans jour chargé à moins de 45 jours : `k = 0`, soit le calcul seul.
4. **Noms des mois.** Nouvelles clés ARB ×3 `hijriMonth` et `hijriMonthShort` (`select` sur 1–12). La lecture de `dateHijri` ignore les lettres turques et la casse : Diyanet écrit « Rebiulevvel », l'app écrit « Rebiülevvel ».
5. **Lecteur d'écran.** Chaque case est lue « 12, 3 Recep 1448 » (`calendarDaySemantics`), avec le nom complet du mois dans la langue de l'app.

## 4. Conséquences

- Aucun changement de données, de clé Hive, de canal ni de notification. Le calcul reste local et ne fait aucun appel réseau.
- Le calendrier dépend de `core/utils/hijri_converter.dart`, qui expose désormais `tabularHijri` (date structurée). `toHijriString` (repli de l'Accueil) est inchangé ; ses mois codés en dur en turc restent dans DEF-08.
- Les lignes de la grille passent de 48 à 52 px minimum, pour loger deux lignes de texte.
- Pour un mois lointain, l'écart de ± 1 jour avec le calendrier officiel est accepté. Il n'est pas signalé dans l'interface.
