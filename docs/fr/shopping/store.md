# Au magasin

La liste possède de grandes zones tactiles, utilisables d’une main et avec des gants.

## Démarrer les courses {#switching-to-shop}

**Aller faire les courses**, en bas de la liste, vous amène d’un toucher dans les courses. Elles occupent tout l’écran : ni barre en haut ni navigation en bas, pour que rien ne gêne. En haut, seulement le nom de la liste et le nombre d’articles restants (« Supermarché · 5 »), puis les articles par rayon dans l’ordre du magasin — sans recherche ni tuiles, chaque ligne avec sa case.

<Shot name="shopping-store" alt="Les courses sur une page à part, avec les cases à cocher" />

Deux boutons se trouvent en bas : **Mode préparation** à gauche et **Ajouter** à droite. **Mode préparation** (ou le geste retour du téléphone) vous ramène à la liste normale. **Terminer les courses** se trouve en haut à droite, à côté du nom de la liste, hors de portée du pouce : c’est l’action unique de chaque course.

WuselWall retient sur cet appareil si vous prépariez ou faisiez les courses. Si vous avez fermé le téléphone au magasin, la liste se rouvre directement dans les courses. Cela ne concerne que cet appareil ; la famille n’en voit rien.

### Prévenir les autres {#telling-the-others}

Quand vous touchez **Aller faire les courses**, les autres adultes de la famille voient dans **Aujourd’hui** : « Sabine fait les courses (Supermarché). Il te faut quelque chose ? » **Ouvrir la liste** les mène à la liste pour qu’ils y ajoutent ce qui manque ; **Compris** masque l’avis pour eux. Les enfants, l’écran mural et vous-même ne le reçoivent pas, et un court message vous confirme que les autres le voient. L’avis vaut pour cette seule sortie : il disparaît quand vous quittez les courses (**Mode préparation**, retour, ou après **Terminer les courses**), au plus tard au bout de deux heures. Si vous rouvrez les courses dans la demi-heure, c’est la même sortie et personne n’est prévenu une seconde fois. Qui ne veut pas recevoir cet avis le désactive pour soi : [Notifications](/fr/settings/reminders).

::: warning Une application fermée n’est pas prévenue
Un serveur de famille auto-hébergé ne peut pas envoyer de messages à l’application. Seul reçoit donc une notification celui dont l’application tourne encore : ouverte, ou juste mise de côté (un iPhone ne la garde que quelques secondes, Android un peu plus longtemps). Si l’application est fermée, l’avis apparaît dans **Aujourd’hui** dès qu’on l’ouvre pendant les courses.
:::

## Cocher {#ticking}

Touchez une ligne pour cocher l’article. Une quantité supérieure à 1 apparaît en pastille en gras « 2× » juste après le nom, impossible de la manquer dans le rayon. Un **appui long** ouvre la [fiche de l’article](/fr/shopping/add#the-item-card) (quantité, précision, catégorie). La ligne reste brièvement à sa place : l’envoi et le tri ont lieu **800 millisecondes après le dernier toucher**. Touchez à nouveau pour annuler immédiatement une coche en attente. Quitter la liste envoie les coches en attente.

Les articles cochés passent dans la section repliée **Dans le chariot**, en bas. Une coche accidentelle s’annule d’un toucher.

<Shot name="shopping-trolley" alt="La section Dans le chariot dépliée" />

## Un oubli ? {#forgot-something}

Le bouton **Ajouter** en bas à droite ouvre la recherche et les tuiles dans une feuille au-dessus de la liste. Vous pouvez y ajouter plusieurs articles à la suite ; la feuille reste ouverte jusqu’à ce que vous la fassiez glisser vers le bas ou reveniez en arrière. Pour arrêter la saisie, touchez le **×** du champ de recherche : il vide le champ et ferme le clavier.

<Shot name="shopping-store-add" alt="La feuille d’ajout au magasin, avec la recherche et les tuiles" />

## Faire les courses à plusieurs {#shopping-at-the-same-time}

Les coches des autres personnes apparaissent en une ou deux secondes, sans recharger.

## Terminer les achats {#finishing-the-trip}

Touchez **Terminer les courses** (les courses se ferment et vous revenez à la liste pour **préparer**) : les articles cochés sont conservés dans l’[historique](/fr/shopping/history), les autres restent sur la liste et les produits achetés alimentent les tuiles. Le bouton devient actif dès qu’un article est coché.

Quand le dernier article est coché ou les courses terminées, le téléphone montre un petit éclat de confettis et vibre légèrement, une fois par course et sans son (voir [Wusel et les couleurs](/fr/guide/wusel#sounds)).

## Sans connexion {#offline}

Ajouter, cocher, modifier les quantités et terminer les achats fonctionne aussi sans réseau. Une petite icône de nuage et un compteur signalent les modifications en attente. Dès que la connexion revient, l’app les envoie dans le bon ordre.

Sur iPhone, l’envoi se fait quand l’app est ouverte. Si vous l’avez fermée sans réseau, rouvrez-la pour synchroniser. La création d’une liste et le changement de liste par défaut nécessitent une connexion.
