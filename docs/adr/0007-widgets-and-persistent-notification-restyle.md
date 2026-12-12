# ADR 0007 — Widgets d'écran d'accueil et notification persistante redessinés

- **Statut** : Accepté
- **Date** : 2026-12-13
- **Portée** : PRD M2 règle 6, M3 ; `05_UI_UX_DESIGN.md` §2 (widgets natifs) ; slice 11.2

---

## 1. Contexte

Les deux widgets Android et la notification persistante n'ont pas changé depuis la v2.7.2 :
- le widget 2×2 affiche un libellé, le nom, l'heure et la ville, sans indiquer le temps restant ;
- le widget 6 horaires colore seulement le texte de la prochaine prière en orange ; les prières passées ressemblent aux prières à venir ;
- les deux widgets gardent le fond vert foncé en mode clair, alors que l'app suit le mode du système ;
- le titre de la notification commence par un emoji (« 🕌 Öğle • 13:04 »).

L'utilisateur veut des widgets plus soignés, en priorité, et une notification plus aboutie.

## 2. Options

| Option | Verdict |
| :--- | :--- |
| **A. Compte à rebours en vedette** : le temps restant, vivant, est le grand chiffre ; nom + heure en dessous ; frise de 6 points pour la journée. | ✅ **Retenu** par l'utilisateur. |
| B. Heure en vedette, compte à rebours en petit. | ❌ Garde le défaut principal : le widget ne répond pas d'un coup d'œil à « combien de temps reste-t-il ? ». |
| **Mode clair : suivre le système** (ressources `values-night`). | ✅ **Retenu** : sauge/menthe en clair, jamais blanc ; vert foncé en sombre. |
| Mode clair : toujours vert foncé. | ❌ Écart avec l'app (ADR 0003). |
| **Notification : frise du jour** (`Notification.ProgressStyle`, Android 16+). | ✅ **Retenu** ; repli sans barre sur les versions antérieures. |
| Notification : simple nettoyage du titre. | ❌ Moins informatif. |
| Notification « Live Update » promue (puce dans la barre d'état). | ❌ Écarté : intrusif pour une notification présente en permanence, permission supplémentaire. |

## 3. Décision

1. **Widget prochaine prière (2×2)** :
   - en haut, icône mosquée et ville ;
   - au centre, compte à rebours natif (`Chronometer` décroissant, chiffres tabulaires) en `accentNext` ;
   - en dessous, « {prière} · {heure} » ;
   - en bas, frise de 6 points : prières passées en vert plein, prochaine en anneau orange, à venir en anneau discret ; la frise décrit le jour de la prochaine prière ;
   - le libellé `next_label` n'est plus affiché ; il devient la description lue par TalkBack ;
   - à partir de 250 dp de large (Android 12+, `RemoteViews` par taille), une variante large étire la frise et nomme chaque prière sous son point.
2. **Widget 6 horaires (3×3)** : en-tête date + ville ; chaque ligne a un point de frise à gauche ; prières passées atténuées ; la prochaine prière du jour, en orange, est posée sur une pastille neutre (l'orange translucide sur vert virait à l'olive, constaté en recette), avec son compte à rebours entre le nom et l'heure.
3. **Couleurs** : ressources `values/` (clair : dégradé menthe `#E6F2EA → #D3E7DA`, texte encre, orange `#8C4A00`, textes un cran plus foncés que l’app pour tenir 4,5:1) et `values-night/` (dégradé `#124225 → #0A2A18`, texte blanc, orange `#FF9000`). Coins : `system_app_widget_background_radius` sur Android 12+, 22 dp sinon.
4. **Aucune nouvelle clé `home_widget`** (INV-08) : tout se déduit de `prayer_schedule_json`, `p_<key>_name`, `city`, `next_label`.
5. **Notification persistante** :
   - titre « {prière} · {heure} » sans emoji, texte = ville, compte à rebours système inchangé ;
   - Android 16+ : `ProgressStyle` du jour de la prochaine prière, un segment par intervalle entre deux prières (Android dessine au plus 4 points et ignore ceux des extrémités), un point orange sur la prochaine, progression arrêtée sur la dernière prière passée (exacte jusqu’à la prochaine mise à jour, faite à chaque prière) ;
   - Flutter envoie aussi les prières **déjà passées du jour** dans `entries` ; le natif les ignorait déjà pour choisir la suivante (`> now`). Le format du canal ne change pas.

## 4. Conséquences

- Le compte à rebours du widget affiche les secondes ; il est rendu par le lanceur, sans réveil de l'app. À l'heure de la prière, l'alarme existante (`+ 2 s`) fait passer à la suivante.
- Le repli Flutter de la notification prend la première entrée **future**, puisque la liste contient désormais des entrées passées.
- La recette se fait sur le Pixel en clair et en sombre ; la frise de la notification ne se vérifie que sur Android 16+.
