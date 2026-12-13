# Photos

Avec les photos, WuselWall montre **vos propres images, tirées de votre propre photothèque** : en diaporama sur l’écran mural quand personne ne s’en sert, en souvenirs de ce jour (« Il y a 1 an ») sur Aujourd’hui et chez les enfants, et sur la page d’un [voyage](/fr/trips/#photos). Pendant quelques semaines après un voyage, ses images apparaissent aussi avec les souvenirs.

**WuselWall ne fait que montrer les images.** Il n’en garde aucune copie, ne partage rien et ne change rien dans votre photothèque : rien n’est envoyé, supprimé ou partagé.

Les photos sont **désactivées** au départ. Vous connectez une photothèque en deux étapes (voir [Activer](#switch-on) et [Connecter Immich](#immich)).

<Shot name="photos-memories" alt="Aujourd’hui avec la carte Souvenirs : de petites images de ce jour des années précédentes" />

## Activer {#switch-on}

1. Un parent active **Photos** sous **Paramètres → Famille → Fonctions** (voir [Activer et désactiver des fonctions](/fr/settings/household#functions)).
2. Le groupe **Photos** apparaît alors dans les paramètres. C’est là que vous connectez la photothèque.

Si vous désactivez à nouveau les photos, elles disparaissent partout dans l’app ; rien n’est supprimé. Vos réglages de la photothèque restent enregistrés.

<Shot name="photos-settings" alt="Le groupe de paramètres Photos avec la photothèque Immich connectée, l’album et les interrupteurs du diaporama et des souvenirs" />

## Connecter la photothèque {#immich}

Pour l’instant, cela fonctionne avec **Immich**, un gestionnaire de photos que vous hébergez vous-mêmes. D’autres photothèques sont prévues : les albums partagés d’OneDrive et d’iCloud. Google Photos ne permet malheureusement pas à d’autres apps d’accéder à vos images.

**Ce qu’il faut d’abord :** votre Immich doit être **joignable depuis Internet**, avec une adresse qui commence par `https://`. Un Immich qui n’est joignable que dans le réseau de la maison ne fonctionne pas : c’est votre serveur WuselWall qui l’interroge, et il n’atteint que des adresses publiques.

### 1. Créer une clé dans Immich

Ouvrez Immich dans le navigateur et allez dans **Paramètres du compte → Clés d’API**. Créez une nouvelle clé, donnez-lui un nom comme « WuselWall » et choisissez exactement ces trois autorisations :

- `asset.read`
- `asset.view`
- `album.read`

Copiez la clé tout de suite : Immich ne l’affiche qu’une fois.

### 2. La connecter dans WuselWall

Ouvrez **Paramètres → Photos** et saisissez :

- **Adresse** : l’adresse de votre Immich, avec `https://` au début
- **Clé API** : la clé d’Immich

Touchez **Connecter**, puis **Tester**.

- **Fonctionne** : tout est bon. La carte indique **Connecté**.
- **Adresse refusée** : l’adresse est inutilisable. Elle doit commencer par `https://` et être joignable depuis Internet. WuselWall n’accepte pas une adresse réservée au réseau de la maison. Le mieux est de la copier depuis la barre d’adresse du navigateur dans lequel Immich fonctionne pour vous depuis l’extérieur.
- **Clé refusée** : Immich ne connaît pas la clé, ou il lui manque l’une des trois autorisations. Créez dans Immich une nouvelle clé avec les trois et saisissez-la.
- **Injoignable** : votre serveur n’arrive pas jusqu’à Immich. Fonctionne-t-il ? L’adresse est-elle bonne ? Immich est-il vraiment joignable depuis Internet ? Essayez l’adresse sur un téléphone en données mobiles, pas en Wi-Fi.
- **Réponse inattendue** : quelque chose répond à cette adresse, mais pas comme Immich. Souvent un autre service se trouve devant, ou l’adresse ne mène pas à Immich lui-même. Vérifiez l’adresse ; à cette adresse, Immich ouvre sa page de connexion.

Personne ne peut relire la clé : la page n’en montre plus tard que les derniers caractères (**Clé …1234**).

**Seuls les parents peuvent le faire.** Les autres adultes voient si une photothèque est **Connecté**, rien de plus. **Déconnecter** met fin à tout d’un coup : les images disparaissent de l’app, et votre serveur n’interroge plus la photothèque. Dans Immich, vous pouvez aussi supprimer la clé.

## Quelles images ? {#album}

Sous **Album**, vous choisissez **Toutes les photos** ou un seul album de votre photothèque.

::: warning Choisissez un album fait pour l’écran mural
**Toute la famille voit ces photos** : les enfants, l’écran mural et donc aussi les invités dans la cuisine. Avec **Toutes les photos**, une image qui n’était pas destinée à tous peut apparaître. Mieux vaut créer dans Immich un album composé pour l’écran mural et le choisir ici. WuselWall ne montre jamais de vidéos, d’images dans la corbeille ni d’images archivées.
:::

## Les interrupteurs {#switches}

Le groupe **Photos** contient :

- **Diaporama sur l’écran mural** : si l’écran mural montre des images quand personne ne s’en sert (activé au départ)
- **Souvenirs** : si les images de ce jour des années précédentes apparaissent sur Aujourd’hui et chez les enfants (activé au départ)

Dans l’affichage **Avancés** (en haut à droite), deux réglages s’ajoutent :

- **Démarre après** : après combien de minutes sans toucher l’écran le diaporama démarre, de 2 à 60 minutes (5 au départ)
- **Photos après un voyage** : pendant combien de semaines après un voyage ses images apparaissent avec les souvenirs, de 1 à 12 semaines, ou **Non** (4 semaines au départ)

## Le diaporama sur l’écran mural {#slideshow}

Sur l’écran mural et sur une tablette partagée qui montre la vue de la famille, le diaporama démarre quand personne n’a touché l’écran pendant les minutes réglées. Il ne démarre pas la nuit, ni quand un événement ou une feuille est ouvert.

- Une nouvelle image arrive toutes les 20 secondes, avec un fondu doux.
- L’image n’est **jamais recadrée** : elle tient en entier sur l’écran, sur un fond sombre.
- En bas figurent le titre (« Il y a 3 ans », le nom d’un voyage) avec la date de l’image, et l’heure.
- **Un contact** met fin au diaporama et la semaine revient. Ce contact ne commande rien en dessous.

Viennent d’abord les images de ce jour et du dernier voyage, puis des images au hasard de votre photothèque. Si une image ne se charge pas, la suivante arrive. Si la photothèque ne répond pas du tout, le diaporama s’arrête et reprend après la prochaine attente.

<Shot name="photos-wall" alt="L’écran mural en diaporama : une image entière à l’écran, avec en dessous son titre, sa date et l’heure" wide />

Plus sur l’écran mural : [Écran mural et enfants](/fr/guide/wall#photos).

## Souvenirs {#memories}

Les images prises ce jour-là les années précédentes forment un groupe par année : **Il y a 1 an**, **Il y a 5 ans**. Il y en a au plus 12 par année, jusqu’à 15 ans en arrière. Sur Aujourd’hui et sur l’écran d’accueil des enfants, la carte **Souvenirs** montre quelques petites images. Un contact les ouvre en grand : glissez de côté pour l’image suivante, et utilisez le bouton de fermeture pour revenir. Rien ne peut être partagé, téléchargé ni supprimé.

S’il n’y a rien pour ce jour, il n’y a pas de carte.

Si les parents règlent **Photos après un voyage**, les images d’un voyage font encore partie des souvenirs pendant ce nombre de semaines après sa fin, sur Aujourd’hui, chez les enfants et dans le diaporama. La page du voyage les montre aussi (voir [Voyages](/fr/trips/#photos)).

## Ce qui arrive à vos images {#privacy}

- **Seul votre serveur parle à votre photothèque.** Les téléphones et l’écran mural reçoivent les images de votre serveur, jamais directement de la photothèque.
- La photothèque voit l’adresse Internet de votre serveur et ce qui est demandé : une date ou un album. **Rien sur qui demande** : ni nom, ni appareil, ni compte.
- **WuselWall ne garde aucune copie.** Une image reste un instant dans la mémoire de l’app, le temps de l’afficher.
- La clé API n’est enregistrée que sur votre serveur. Aucun appareil ne peut la lire, pas même le vôtre.
- WuselWall ne change jamais rien dans la photothèque. La clé ne peut que lire et afficher.
