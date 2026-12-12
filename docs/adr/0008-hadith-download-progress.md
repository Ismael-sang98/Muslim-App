# ADR 0008 — Progression du téléchargement d'un recueil de hadiths

- **Statut** : Accepté
- **Date** : 2026-12-13
- **Portée** : PRD M12 règle 2 ; TRD §3.3 ; `05_UI_UX_DESIGN.md` §3 (`HadithHome`) ; slice 11.3

---

## 1. Contexte

Recette 2.8.0 du 2026-12-13 sur le Pixel, sur un Wi-Fi de résidence lent (KYK) :
- un recueil pèse environ 1,7 Mo compressé (gzip), soit 6 à 10 Mo de JSON ;
- le téléchargement de `tur-muslim` a pris **2 min** (environ 14 Ko/s) ;
- pendant ce temps, l'écran n'affiche que des cartes grises de chargement, sans aucun signe d'avancement. L'utilisateur a conclu que « les hadiths ne chargent pas ».

La 2.7.2 se comportait de la même façon. Ce n'est pas une régression, mais un défaut d'expérience.

Deux causes techniques :
- Dio décompresse le gzip à la volée et perd alors la taille totale (`contentLength = -1`). Aucun pourcentage n'est donc calculable.
- Faute de taille connue, le JSON de 6 à 10 Mo est décodé sur le thread UI.

## 2. Options

| Option | Verdict |
| :--- | :--- |
| **A. Afficher la progression** : pourcentage et barre au-dessus des cartes de chargement, plus une phrase qui rassure (« une seule fois, ensuite hors ligne »). | ✅ **Retenu** par l'utilisateur. |
| B. Publier tel quel, comme la 2.7.2. | ❌ L'écran paraît bloqué jusqu'à 2 min. |
| C. Embarquer les recueils dans l'APK. | ❌ 8 recueils × 3 langues, soit plusieurs dizaines de Mo dans l'APK. |

## 3. Décision

1. `HadithApi` reçoit le corps **compressé**, en octets, sur un client HTTP dédié qui ne décompresse pas (`autoUncompress = false`). La taille totale (`Content-Length`) est donc connue.
2. La décompression gzip, le décodage UTF-8 et le `jsonDecode` se font **hors du thread UI** (`compute`). Un corps non compressé est accepté aussi.
3. `fetchEdition(edition, onProgress:)` transmet les octets reçus et le total. Un total inconnu (`≤ 0`) donne une progression indéterminée.
4. La fraction affichée vient d'une règle pure, `downloadFraction(received, total)`. Elle vaut `null` si le total est inconnu, sinon elle est bornée à [0, 1] et arrondie au pour cent inférieur. L'état ne change donc qu'à chaque point de pourcentage.
5. `hadithDownloadProgressProvider` est un état par clé d'édition, en `autoDispose`. Il n'est observé que pendant le chargement, puis il est libéré. Un nouvel essai repart donc de zéro.
6. Sur `HadithHome`, pendant le chargement, un bloc s'affiche au-dessus des cartes de chargement :
   - le libellé « Téléchargement du recueil… 35 % », ou sans pourcentage si le total est inconnu ;
   - une barre de progression `accentPositive` ;
   - la phrase « Une seule fois : il restera disponible hors ligne. »

   Une lecture depuis le cache est trop brève pour que ce bloc apparaisse.
7. La carte « Hadith du jour » du Hub ne change pas : cartes de chargement, ou carte masquée en cas d'erreur.

## 4. Conséquences

- Trois nouvelles clés ARB ×3 : `hadithDownloading`, `hadithDownloadingPercent` et `hadithDownloadOnce`.
- Les délais Dio ne changent pas (10 s pour la connexion, 15 s entre deux blocs reçus). Une connexion qui ne reçoit plus rien finit toujours en `NET_TIMEOUT`.
- Le format du cache `hadith_cache` est inchangé. Les éditions déjà en cache restent valides.
