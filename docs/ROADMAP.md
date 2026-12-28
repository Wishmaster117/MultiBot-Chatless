# MultiBot Chatless et Bridge — Feuille de route

**État au 28 décembre 2026** · [Guide de diagnostic](DEBUG_RUNBOOK.md) · [Historique des audits][archives]

L’addon 4.0 et le Bridge utilisent leurs branches `main`. Le suivi des quêtes pour Questie-335
et les alertes de récolte sont intégrés. La prochaine étape est de vérifier la reconnexion
automatique des groupes, puis de terminer les essais de compatibilité avec Playerbots.

Une fusion confirme la présence du changement dans le dépôt. La compilation et les essais
en jeu sont suivis séparément. Les cases ci-dessous restent ouvertes tant que les résultats
n’ont pas été consignés pour les révisions testées.

## Révisions de référence

| Composant | Révision | Portée |
| --- | --- | --- |
| [MultiBot Chatless][addon] | `95757f5` | Dernière fusion prise en compte, guide joueur et crédits. |
| [Bridge][bridge] | `94b81dc` | Documentation après intégration du suivi des quêtes. |
| Playerbots | `43b4ac6` → `dae520d` | Comparaison du 26 décembre entre `master` et `test-staging`. |
| AzerothCore | `020e207` | Branche `Playerbot` utilisée pour le bilan du 26 décembre. |

Les deux dernières lignes identifient les sources du bilan. Elles ne garantissent pas la version
installée sur un serveur ni la synchronisation des copies locales.

## Priorités de reprise

### 1. Vérifier la reconnexion des groupes

Le [signalement nº 114](https://github.com/Wishmaster117/MultiBot-Chatless/issues/114) décrit la connexion involontaire
de personnages humains hors ligne lors du retour dans un groupe. Le rapport concerne l’addon
`2ba6c39` et le Bridge `d0bdf1d`. La cause reste à établir.

- [ ] Reproduire sur un serveur de test avec des comptes dédiés. Former un groupe avec un bot
  autorisé et un personnage humain hors ligne, puis reconnecter le chef.
- [ ] Distinguer une demande automatique de l’addon, une action manuelle sur la bannière
  et une reconnexion déclenchée par le serveur. Comparer avec l’addon désactivé.
- [ ] Vérifier qu’une place dans le groupe ne suffit jamais à autoriser la connexion du personnage.
  Consigner les résultats avant de choisir une correction côté addon ou Bridge.

### 2. Terminer les vérifications de compatibilité avec Playerbots

Le bilan du 26 décembre couvre 21 demandes de fusion entre les deux révisions Playerbots ci-dessus.
L’analyse n’a pas identifié de rupture supplémentaire du protocole. Deux points demandent des essais.

**Journal de quêtes.** Dans `BuildQuestEntries`, une liste vide après filtrage peut entraîner
une lecture en base. Si le bot ne possède que des quêtes en cours, une liste `COMPLETED` vide
est pourtant normale. La réapparition d’une quête abandonnée avant sauvegarde reste à reproduire.

- [ ] Avec le comportement New RPG actif, préparer 23, 24 puis 25 quêtes. Comparer les emplacements
  en mémoire avec `ALL`, `COMPLETED` et `INCOMPLETED` avant et après abandon, puis après sauvegarde.
- [ ] Tester le dernier abandon, la réutilisation d’un emplacement et le rafraîchissement d’un menu ouvert.
  Préserver la notification d’abandon. Ne modifier le recours à la base qu’après confirmation du problème.

**Équipement automatique.** Sur la révision de test étudiée, `Playerbots.RandomGearScoreRatio`
peut faire varier le choix de l’objet. Le plan annonce une qualité et un niveau cible.
Le réglage effectif du serveur reste à relever.

- [ ] Comparer les valeurs `0.5` et `1` en mode normal puis avec réinitialisation.
  Vérifier les emplacements vides, la chemise, le tabard, les sacs et le résultat affiché.
  **Réserver la réinitialisation à un bot de test dont l’équipement peut être perdu.**
- [ ] Compiler `worldserver` sur une copie de test avec les révisions retenues. Relever les avertissements.
  Garder Playerbots en lecture seule et limiter les adaptations au Bridge ou à l’addon.

### 3. Exécuter les essais en jeu regroupés

| À vérifier | Résultat attendu |
| --- | --- |
| Questie-335 | Lecture ponctuelle disponible sans diffusion. Avec diffusion, renouvellement, annulation et sortie du groupe fonctionnent. |
| Accès aux quêtes | Lire les objectifs d’un bot du groupe appartenant à un autre compte ne donne aucun droit de commande. |
| Récolte | Vérifier la cloche, les métiers, la portée, le combat et les doublons. Sans TomTom, le texte et le son restent utilisables. |
| Inventaire | Vérifier le contenu exact des sacs, l’argent, les objets de quête, les ventes par lot et les échanges. |
| Déplacements | Tester `Grind` et `Flee` pendant un trajet, une destination inaccessible, une téléportation et un changement d’instance. |
| Combat | Vérifier les suspensions d’attaque, les soins hors portée, l’évitement des zones dangereuses et les sorts canalisés. |
| Création et entretien | Contrôler les réactifs après apprentissage, les glyphes, les sacs pleins et la création d’un chevalier de la mort. |
| Groupes et raids | Tester les familiers et les tanks à SSC, Gruul, la Damoiselle, Hyjal et les changements de formation. |
| Interface | Tester zéro, un puis plusieurs bots, `/reload`, reconnexion, réglages enregistrés et absence d’erreurs Lua. |

Pour chaque essai, relever les quatre révisions, la configuration, les étapes et le résultat.
Le [guide de diagnostic](DEBUG_RUNBOOK.md) décrit les mesures à joindre en cas d’échec.

## Changements intégrés depuis le bilan du 3 octobre

### Addon

- [nº 87](https://github.com/Wishmaster117/MultiBot-Chatless/pull/87) — intégration de la branche Chatless dans `main`.
- [nº 91](https://github.com/Wishmaster117/MultiBot-Chatless/pull/91) [nº 93](https://github.com/Wishmaster117/MultiBot-Chatless/pull/93) [nº 94](https://github.com/Wishmaster117/MultiBot-Chatless/pull/94) [nº 100](https://github.com/Wishmaster117/MultiBot-Chatless/pull/100) [nº 101](https://github.com/Wishmaster117/MultiBot-Chatless/pull/101) [nº 106](https://github.com/Wishmaster117/MultiBot-Chatless/pull/106) — comptage du groupe, objets absents du cache, inventaire,
  ventes et échanges, y compris l’emplacement des objets qui ne seront pas échangés.
- [nº 95](https://github.com/Wishmaster117/MultiBot-Chatless/pull/95) [nº 96](https://github.com/Wishmaster117/MultiBot-Chatless/pull/96) [nº 97](https://github.com/Wishmaster117/MultiBot-Chatless/pull/97) — explication des attaques suspendues, spécialisation Discipline et retours
  du créateur de bots et des enchantements.
- [nº 99](https://github.com/Wishmaster117/MultiBot-Chatless/pull/99) — alertes de récolte et points de passage facultatifs avec TomTom.
- [nº 102](https://github.com/Wishmaster117/MultiBot-Chatless/pull/102) [nº 103](https://github.com/Wishmaster117/MultiBot-Chatless/pull/103) [nº 104](https://github.com/Wishmaster117/MultiBot-Chatless/pull/104) [nº 105](https://github.com/Wishmaster117/MultiBot-Chatless/pull/105) — recherche dans Itemus, raccourcis clavier, taille de barre et candidats au butin en raid.
- [nº 107](https://github.com/Wishmaster117/MultiBot-Chatless/pull/107) [nº 109](https://github.com/Wishmaster117/MultiBot-Chatless/pull/109) [nº 110](https://github.com/Wishmaster117/MultiBot-Chatless/pull/110) [nº 111](https://github.com/Wishmaster117/MultiBot-Chatless/pull/111) — mises à jour protégées en combat, verrouillage des barres,
  chargement des bibliothèques et compatibilité avec les fenêtres d’inspection personnalisées.
- [nº 113](https://github.com/Wishmaster117/MultiBot-Chatless/pull/113) — explication du butin systématique pour les objets de quête dans les huit langues.
- [nº 98](https://github.com/Wishmaster117/MultiBot-Chatless/pull/98) [nº 108](https://github.com/Wishmaster117/MultiBot-Chatless/pull/108) [nº 115](https://github.com/Wishmaster117/MultiBot-Chatless/pull/115) — contrôles de qualité, revues automatiques, guide joueur et crédits.

### Bridge

- [nº 41](https://github.com/Wishmaster117/mod-multibot-bridge/pull/41) [nº 46](https://github.com/Wishmaster117/mod-multibot-bridge/pull/46) [nº 53](https://github.com/Wishmaster117/mod-multibot-bridge/pull/53) [nº 57](https://github.com/Wishmaster117/mod-multibot-bridge/pull/57) [nº 63](https://github.com/Wishmaster117/mod-multibot-bridge/pull/63) — races personnalisées, configuration Playerbots, équipement automatique,
  gestion des temps de recharge et rangs des sorts.
- [nº 50](https://github.com/Wishmaster117/mod-multibot-bridge/pull/50) — événements d’équipement et journaux facultatifs avec rotation.
- [nº 58](https://github.com/Wishmaster117/mod-multibot-bridge/pull/58) [nº 59](https://github.com/Wishmaster117/mod-multibot-bridge/pull/59) [nº 64](https://github.com/Wishmaster117/mod-multibot-bridge/pull/64) [nº 65](https://github.com/Wishmaster117/mod-multibot-bridge/pull/65) [nº 67](https://github.com/Wishmaster117/mod-multibot-bridge/pull/67) [nº 70](https://github.com/Wishmaster117/mod-multibot-bridge/pull/70) — ouverture d’objets, regroupement des piles, inventaire et argent,
  paiements, échanges et protection des objectifs de quête lors des ventes.
- [nº 60](https://github.com/Wishmaster117/mod-multibot-bridge/pull/60) [nº 61](https://github.com/Wishmaster117/mod-multibot-bridge/pull/61) [nº 66](https://github.com/Wishmaster117/mod-multibot-bridge/pull/66) [nº 71](https://github.com/Wishmaster117/mod-multibot-bridge/pull/71) — suspensions d’attaque, formations, autorisations et interruption des trajets.
- [nº 62](https://github.com/Wishmaster117/mod-multibot-bridge/pull/62) [nº 68](https://github.com/Wishmaster117/mod-multibot-bridge/pull/68) [nº 69](https://github.com/Wishmaster117/mod-multibot-bridge/pull/69) — lancement automatique des sorts du familier confié à Playerbots,
  recommandations de butin et initialisation des réactifs.
- [nº 54](https://github.com/Wishmaster117/mod-multibot-bridge/pull/54) [nº 38](https://github.com/Wishmaster117/mod-multibot-bridge/pull/38) — alertes de récolte et suivi des quêtes. Les alertes et la diffusion des changements
  de progression sont désactivées par défaut. Les lectures ponctuelles de quêtes restent disponibles.
- [nº 72](https://github.com/Wishmaster117/mod-multibot-bridge/pull/72) — [documentation du serveur][guide], configuration, intégrations, protocole et permissions.

Pour la PR [nº 38](https://github.com/Wishmaster117/mod-multibot-bridge/pull/38), les compilations [Windows][win], [Linux][linux] et [macOS][mac] ont réussi
sur la fusion de test `938dc1c`, avec le correctif `bead56f`. Elles ne couvrent pas les essais en jeu.

## Discussion en jeu et travaux différés

- [ ] Reprendre l’audit des appels automatiques encore actifs, notamment `.account`.
  Remplacer les échanges techniques utiles par des réponses structurées et des messages locaux traduits.
- [ ] Préserver les messages `SAY`, les salutations et les réponses manuelles à
  `who`, `co ?`, `nc ?`, `ss ?`, `co ,?` et `nc ,?`.
- [ ] Contrôler les échanges d’objets. La suppression de la détection de secours
  `tradePartner` / `autoDetected` avait rétabli les chuchotements `=== Inventory ===`.
  Conserver ce filtre jusqu’à validation d’un remplacement dans les conditions réelles d’échange.
- [ ] Réévaluer les anciens sujets différés après les changements d’inventaire et de vente.
  Vérifier les retraits exacts en banque personnelle et de guilde, `SOURCE_STALE`, `SELL_GREY`
  et le déplacement des sacs équipés eux-mêmes (`BAG_MOVE`).
- [ ] Reprendre séparément les tickets [nº 19](https://github.com/Wishmaster117/MultiBot-Chatless/issues/19)
  sur les sorts automatiques des familiers et [nº 3](https://github.com/Wishmaster117/MultiBot-Chatless/issues/3)
  sur la fenêtre de statistiques. La PR [nº 62](https://github.com/Wishmaster117/mod-multibot-bridge/pull/62) ne clôt pas la demande de réglage côté addon.
- [ ] Terminer les contrôles de non-régression, consigner les résultats et archiver les rapports.
  L’intégration du module externe Beast Master reste reportée après cette étape.

## Historique et contributions

Le [dossier historique du 3 octobre][archives] conserve les clôtures par fonctionnalité,
les empreintes de contrôle, les résultats des essais antérieurs et les références des contributions
de Jellypowered. Les chemins locaux et les anciennes consignes de reprise y sont datés.

Les [crédits du projet](../README.md#contributors) associent les contributions récentes
aux demandes de fusion. Lors de chaque mise à jour, distinguer les changements intégrés,
les compilations réussies et les validations en jeu.

[addon]: https://github.com/Wishmaster117/MultiBot-Chatless/commit/95757f587d45fc20c930ef17d0b49070d702faf0
[bridge]: https://github.com/Wishmaster117/mod-multibot-bridge/commit/94b81dc9240e7e723c9bf3a3450f78a3d6bb89db
[archives]: https://github.com/Wishmaster117/MultiBot-Chatless/blob/95757f587d45fc20c930ef17d0b49070d702faf0/docs/ROADMAP.md
[guide]: https://github.com/Wishmaster117/mod-multibot-bridge#documentation
[win]: https://github.com/Wishmaster117/mod-multibot-bridge/actions/runs/52319475796
[linux]: https://github.com/Wishmaster117/mod-multibot-bridge/actions/runs/52333053091
[mac]: https://github.com/Wishmaster117/mod-multibot-bridge/actions/runs/52333106933
