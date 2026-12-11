# Documentation — Muslim App (`namaz_vakti`)

Suite de spécification **SpecForge** (profil *Full Enterprise*, mode *retro-spec + roadmap de refactoring*), rédigée en français ; identifiants de code en anglais. État de la porte : voir [`.spec-state.json`](./.spec-state.json).

| # | Document | Contenu | Quand le lire |
| :---: | :--- | :--- | :--- |
| — | [GLOSSARY.md](./GLOSSARY.md) | Langage ubiquitaire, identifiants canoniques vs legacy persistés, énumérations | Avant de nommer quoi que ce soit |
| 01 | [01_PRD.md](./01_PRD.md) | Vision, personas, invariants INV-01…12, modules M1…M14, formules §5 avec exemples, registre des défauts DEF-01…23 | Avant toute slice |
| 02 | [02_TRD_SPECIFICATION_TECHNIQUE.md](./02_TRD_SPECIFICATION_TECHNIQUE.md) | Architecture, sécurité, contrats API/MethodChannel/home_widget, repositories, algorithmes TX-01…11, tâches de fond, variables d'environnement | Pour tout code `data/`, `application/`, `core/platform/` |
| 03 | [03_APPFLOW.md](./03_APPFLOW.md) | Carte des écrans, 8 machines à états, 6 diagrammes de séquence | Pour tout Notifier ou navigation |
| 04 | [04_DATABASE_SCHEMA.md](./04_DATABASE_SCHEMA.md) | Modèles Hive, dictionnaire des 7 box, stockage hors Hive, init & migrations | Avant de toucher la persistance |
| 05 | [05_UI_UX_DESIGN.md](./05_UI_UX_DESIGN.md) | Tokens (couleurs clair/sombre, typo, espacements, rayons, motion), composants, écrans, accessibilité | Pour tout code `presentation/` |
| 06 | [06_CODING_RULES.md](./06_CODING_RULES.md) | 15 commandements, structure, couches, erreurs/logs, Git, `verify.sh`, anti-patterns | Toujours |
| 07 | [07_IMPLEMENTATION_PLAN.md](./07_IMPLEMENTATION_PLAN.md) | Slices 0…11 + finale, cases à cocher, backlog | Pour savoir quoi faire ensuite |
| 08 | [08_TESTING_STRATEGY.md](./08_TESTING_STRATEGY.md) | Pyramide, zones obligatoires, fixtures, commandes, CI, recette manuelle | Pour écrire les tests |
| 09 | [09_RBAC_PERMISSIONS.md](./09_RBAC_PERMISSIONS.md) | Acteurs, matrice CRUD, permissions Android, isolation | Avant d'ajouter une permission ou un composant natif |
| — | [ERROR_CATALOG.md](./ERROR_CATALOG.md) | `AppException`, codes stables, gravité, clés ARB, récupération | Pour toute gestion d'erreur |
| — | [PROD_CONFIG.md](./PROD_CONFIG.md) | Matrice de durcissement (sécurité, données, stockage, intégrations, binaire, déploiement) | Slice finale et chaque release |
| — | [adr/0001-stack-and-architecture.md](./adr/0001-stack-and-architecture.md) | Stack, architecture cible, proxy v1, secrets | Avant toute décision structurante |
| — | [adr/0002-material-ui-migration-deferred.md](./adr/0002-material-ui-migration-deferred.md) | Report de la migration `material_ui`, analyseur | Avant de toucher `analysis_options.yaml` |
| — | [adr/0003-light-theme-per-screen-rollout.md](./adr/0003-light-theme-per-screen-rollout.md) | Thème clair activé écran par écran (`LegacyScaffold` → `AppScaffold`) | Avant de migrer un écran ou de toucher au thème |
| — | [adr/0004-ui-refinement-per-slice.md](./adr/0004-ui-refinement-per-slice.md) | Raffinement de l'interface intégré aux slices (ordre de l'Accueil, `AppTopBar`, placement des actions, couleur, mouvement) | Avant de migrer un écran |
| — | [adr/0005-compact-home.md](./adr/0005-compact-home.md) | Accueil compact : ville alignée à droite, liste des prières repliable dans la carte de la prochaine prière | Avant de modifier l'Accueil |

Gouvernance racine : [`AGENTS.md`](../AGENTS.md) (constitution), [`CLAUDE.md`](../CLAUDE.md), [`.cursorrules`](../.cursorrules), [`.env.example`](../.env.example).

Flux de travail : `spec-slice` (exécuter la prochaine slice) · `spec-evolve` (nouvelle exigence ⇒ ADR + mise à jour des docs **avant** le code) · `spec-audit` (conformité code ↔ spec et `PROD_CONFIG`).
