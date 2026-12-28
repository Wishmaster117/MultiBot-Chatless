# MultiBot Chatless — Guide de diagnostic en jeu

Ce guide concerne la version 4.0 de l’addon pour WoW 3.3.5a. La commande `/mbdebug`
permet d’observer une action précise, de mesurer les appels de l’interface et de préparer
un signalement. Les options de diagnostic sont désactivées par défaut.

[Feuille de route](ROADMAP.md) · [Guide de Raidus en anglais](RAIDUS_GUIDE.md)

## Reproduire un problème

1. Note le nombre de bots, la composition du groupe et l’action à tester.
2. Tape `/reload`, puis `/mbdebug all off`. Reproduis le problème une fois sans diagnostic.
3. Active uniquement le domaine concerné. Pour un problème de liste de bots, tape `/mbdebug on roster`.
4. Répète les mêmes actions. Relève le premier message inattendu, l’heure et toute erreur Lua.
5. Conserve les résultats **avant** de remettre les compteurs à zéro ou de recharger l’interface.
6. Tape `/mbdebug all off`, puis `/mbdebug list` pour vérifier le retour à l’état normal.

Les mots utilisés dans les commandes restent en anglais, quelle que soit la langue du jeu.
Saisis une commande à la fois dans la fenêtre de discussion.

## Commandes

| Commande | Effet |
| --- | --- |
| `/mbdebug list` | Affiche les domaines et leur état. |
| `/mbdebug on roster` | Active le diagnostic de la liste des bots. |
| `/mbdebug off roster` | Désactive ce diagnostic. |
| `/mbdebug toggle roster` | Inverse son état. |
| `/mbdebug all on` | Active tous les domaines. À réserver aux essais très courts. |
| `/mbdebug all off` | Désactive tous les domaines. |
| `/mbdebug counters` | Affiche jusqu’à 25 compteurs, triés par nom. |
| `/mbdebug counters reset` | Efface les valeurs accumulées. |
| `/mbdebug enchant` | Demande au Bridge un diagnostic des enchantements d’arme du bot ciblé. |
| `/mbdebug enchant Mira` | Interroge un bot par son nom. Remplace `Mira` par le nom du bot. |

Pour les commandes `on`, `off` et `toggle`, remplace `roster` par le domaine voulu.

| Domaine | Utile pour |
| --- | --- |
| `core` | Fonctionnement général de l’addon |
| `options` | Réglages de l’interface |
| `scheduler` | Appels différés et minuteries |
| `roster` | Présence des bots et listes de personnages |
| `quests` | Quêtes |
| `spellbook` | Grimoire |
| `migration` | Migration des données enregistrées |
| `perf` | Compteurs de performance |

La commande `enchant` nécessite un Bridge connecté et compatible. Si elle échoue,
vérifie la cible, le nom du bot et la connexion au serveur avant de recommencer.

## Mesurer un ralentissement

Choisis une durée de deux à cinq minutes. Garde le même groupe et reproduis les mêmes
gestes lors de chaque essai, par exemple ouvrir la liste, la rafraîchir puis ouvrir un inventaire.

```text
/mbdebug all off
/mbdebug on perf
/mbdebug counters reset
```

Effectue le scénario, puis tape `/mbdebug counters`. Copie les valeurs ou prends une capture.
Seuls les compteurs activés par `perf` permettent de mesurer cette séquence.
La mention `... +N` indique que d’autres compteurs existent au-delà des 25 affichés.

| Compteur | Interprétation |
| --- | --- |
| `events.total` | Nombre d’événements reçus pendant la mesure. |
| `handler.onupdate.calls` | Nombre de passages dans la boucle de mise à jour. |
| `handler.onupdate.elapsed` | Somme des intervalles entre mises à jour. Cette valeur ne mesure pas le temps processeur du gestionnaire. |
| `throttle.enqueued` et `throttle.sent` | Nombre de commandes mises en attente et envoyées. |

Si les mises en attente dépassent les envois, relève à nouveau les compteurs après quelques
secondes sans action. Un écart ponctuel pendant une rafale ne suffit pas à démontrer une surcharge.
Pour comparer deux essais, remets les compteurs à zéro entre les deux et garde la même durée.

## Vérifier les messages de discussion

Active brièvement `/mbdebug on core` et répète l’action qui déclenche les messages.
Certains diagnostics limitent les répétitions par clé. Le nombre de lignes visibles peut donc
être inférieur au nombre d’appels. Désactive ensuite les diagnostics et refais le test.

Distingue les échanges techniques automatiques des réponses attendues à une commande
manuelle. Par exemple, `who` et `ss ?` doivent toujours obtenir une réponse normale.

## Terminer le test et signaler le problème

Après avoir enregistré tes mesures, exécute ces commandes.

```text
/mbdebug all off
/mbdebug counters reset
/mbdebug list
```

Dans un [signalement](https://github.com/Wishmaster117/MultiBot-Chatless/issues), indique
la version du client, de l’addon et du Bridge, les révisions du serveur si tu les connais,
les étapes exactes, le résultat attendu et le résultat observé. Ajoute les domaines activés,
la durée, les compteurs et la première erreur Lua. Masque les informations personnelles.

Pour un problème côté serveur, consulte aussi le [guide des journaux du Bridge][logs] en anglais.

[logs]: https://github.com/Wishmaster117/mod-multibot-bridge/blob/main/docs/CONFIGURATION.md#collect-diagnostics
