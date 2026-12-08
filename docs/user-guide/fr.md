---
title: Le guide complet
subtitle: Tout ce que votre console sait faire, pas à pas
contents: Sommaire
version: Pour OwneetOS 0.1
back: owneetos.org
backtext: OwneetOS fait d’un PC une console de jeu qui se joue à la manette, depuis le canapé : vos jeux Steam et GOG, vos propres jeux pour d’autres consoles avec le programme d’émulation, vos vidéos et votre musique, et les applis de streaming que vous choisissez.
licence: OwneetOS est un logiciel libre, sous la GNU General Public License 3.0 ou ultérieure. Steam, GOG et les autres noms de ce guide sont des marques de leurs propriétaires et indiquent seulement ce qui fonctionne avec OwneetOS ; OwneetOS n’est pas affilié à eux.
---

## Bienvenue

Ce guide montre tout ce que sait faire OwneetOS : comment l’installer, comment vous repérer sur la console, et comment
jouer, regarder et écouter. Chaque écran de ce guide est un vrai écran de la console.

### Une manette suffit

Vous utilisez toute la console avec une manette, du premier démarrage au dernier jeu. Les boutons sont dessinés comme la
console les dessine en bas de chaque écran : {A} choisit, {B} revient en arrière, {LB} et {RB} passent d’une section à
l’autre, et {Home} (le bouton central de la manette) vous ramène toujours à la console.

> Avec une manette PlayStation ou Nintendo, la console dessine les boutons de cette manette : ce guide utilise ceux de
> la Xbox.

### Comment est faite la console

La console a quatre sections, côte à côte dans la barre du haut : **Accueil**, **Bibliothèque**, **Applis** et
**Paramètres**. {LB} et {RB} passent de l’une à l’autre. En bas de chaque écran, la console vous dit ce que fait chaque
bouton à cet endroit.

## Avant de commencer

### Configuration requise

| | Minimum | Recommandé |
|---|---|---|
| Processeur | 64 bits (x86-64) | 64 bits (x86-64) |
| Firmware | UEFI | UEFI |
| Mémoire | 4 Go de RAM | 8 Go de RAM |
| Graphismes | n’importe quelle carte | avec prise en charge de Vulkan |
| Stockage | 32 Go | 32 Go + la place qu’il faut pour vos jeux |
| Pour installer | une clé USB de 4 Go ou plus | une clé USB de 4 Go ou plus |
| Manette | Bluetooth, ou avec un câble | Bluetooth, ou avec un câble |

> Sans Vulkan, la console passe en **mode réduit** : l’accueil ne peut pas s’ouvrir par-dessus un jeu en cours, donc un
> appui court sur {Home} ne fait rien et le maintenir 2 secondes ferme le jeu ; les jeux qui exigent Vulkan ne
> démarrent pas.

Tout ce que contient la clé USB est effacé quand vous y écrivez OwneetOS : vérifiez qu’elle est vide.

### Votre PC démarre-t-il en mode UEFI ?

1. Dans Windows, ouvrez Démarrer, tapez `msinfo32` et ouvrez **Informations système**.
2. Cherchez la ligne **Mode BIOS**. **UEFI** : votre PC convient à OwneetOS. **Hérité** (Legacy) : le PC démarre à
   l’ancienne ; la plupart des PC à partir de 2012 peuvent passer en UEFI dans les réglages du firmware (voir « Démarrer
   le PC depuis la clé »). Un PC qui ne peut pas passer en UEFI ne convient pas à OwneetOS.

> L’installation efface tout le disque que vous choisissez, Windows compris. Copiez d’abord sur un autre disque ce que
> vous voulez garder.

## Installer OwneetOS

### Télécharger OwneetOS

OwneetOS est un seul fichier, une **image ISO** d’environ 2 Go. Appuyez sur **Télécharger** en haut à droite
d’owneetos.org : le lien vous mène à SourceForge, où le téléchargement commence. Le nom du fichier ressemble à
`owneetos-X.Y.Z-x86_64.iso`, où X, Y et Z sont le numéro de version.

### Vérifier le téléchargement

Deux vérifications, pour qui le souhaite. Elles ne sont pas nécessaires pour installer OwneetOS.

**Le fichier est-il complet ?** Sur la même page, téléchargez aussi `owneetos-X.Y.Z-x86_64.iso.sha256`, dans le même
dossier que l’ISO, puis calculez le code du fichier :

- **Windows** : dans ce dossier, ouvrez PowerShell et tapez `Get-FileHash owneetos-X.Y.Z-x86_64.iso`.
- **macOS** : dans le Terminal, dans ce dossier, tapez `shasum -a 256 owneetos-X.Y.Z-x86_64.iso`.
- **Linux** : dans un terminal, dans ce dossier, tapez `sha256sum -c owneetos-X.Y.Z-x86_64.iso.sha256` : il doit
  afficher **OK**.

Sous Windows et macOS, ouvrez le fichier `.sha256` avec un éditeur de texte : son long code doit être le même que celui
que vous avez obtenu (majuscules ou minuscules ne comptent pas). Sinon, téléchargez de nouveau l’ISO.

**Vient-il vraiment de nous ?** Il vous faut GnuPG (sous Windows, Gpg4win). Téléchargez aussi
`owneetos-X.Y.Z-x86_64.iso.sig`, notre signature, et notre clé publique `owneetos.asc` depuis owneetos.org, dans le
même dossier. Importez la clé une seule fois avec `gpg --import owneetos.asc`, puis vérifiez la signature avec
`gpg --verify owneetos-X.Y.Z-x86_64.iso.sig`. Il doit afficher **Good signature from "OwneetOS Package Signing"**, avec
l’empreinte de la clé principale `FB07 64E1 F8F7 111F C9F1 ACBB 874D 5B9F F4F1 5714`.

### Écrire l’image téléchargée

Tout ce qui se trouve sur la clé est effacé. Vous pouvez utiliser un programme gratuit, par exemple :

- **balenaEtcher** (Windows, macOS, Linux) : choisissez l’ISO, choisissez la clé, puis Flash.
- **Ventoy** (Windows, Linux) : installez-le une fois sur la clé, puis copiez l’ISO sur la clé comme n’importe quel
  fichier. La clé peut aussi garder d’autres ISO.

### Démarrer le PC depuis la clé

Branchez la clé, allumez le PC et appuyez aussitôt, plusieurs fois, sur la touche du menu de démarrage. Choisissez la clé
USB : elle apparaît sous son nom ou sous celui de son fabricant (par ex. « USB HDD »). Si elle apparaît deux fois,
choisissez l’entrée avec « UEFI ».

| Fabricant de la carte mère | Menu de démarrage | Réglages du firmware |
|---|---|---|
| Acer | F12 (activez d’abord « F12 Boot Menu » dans le firmware) | F2 (PC de bureau : Suppr) |
| ASUS | Échap (portables), F8 (PC de bureau) | F2 ou Suppr |
| Dell | F12 | F2 |
| HP | Échap, puis F9 | Échap, puis F10 |
| Lenovo | F12, ou le bouton Novo | F2 (IdeaPad, Yoga), F1 (ThinkPad, PC de bureau) |
| MSI | F11 | Suppr |
| Gigabyte | F12 | Suppr |
| ASRock | F11 | F2 ou Suppr |
| Microsoft Surface | maintenir Volume bas, appuyer sur Marche | maintenir Volume haut, appuyer sur Marche |

Les touches peuvent changer d’un modèle à l’autre : souvent, le PC les affiche un instant à l’allumage. Sur les
portables, il peut falloir Fn avec la touche F.

**Aucune touche ne marche ?** Depuis Windows : Paramètres → Système → Récupération → Démarrage avancé → Redémarrer
maintenant, puis « Utiliser un périphérique » (la clé), ou Dépannage → Options avancées → Paramètres du microprogramme
UEFI.

**Dans les réglages du firmware**, si la clé ne démarre pas ou si le PC est en Legacy :

- **Secure Boot : désactivé.** Souvent dans Security, Boot ou Authentication. Certains PC ne le laissent changer
  qu’après avoir défini un mot de passe du firmware (supervisor).
- **Legacy ou CSM : désactivé**, pour que le PC démarre en UEFI.
- Enregistrez et quittez, souvent avec F10.

> Avec Secure Boot désactivé, certains jeux Windows avec anti-triche ne fonctionnent pas : ils exigent Secure Boot et ne
> fonctionnent pas sous OwneetOS.

### L’essayer d’abord

La clé démarre OwneetOS tel quel, sans l’installer : faites le tour, essayez la manette et le réseau. Rien n’est écrit
sur les disques du PC, et rien n’est gardé à l’extinction.

![Démarré depuis la clé : la bande en haut l’installe.](user-guide-stick/01-live-home.png)

### Installer avec la manette

Choisissez **Installer OwneetOS** sur l’accueil (ou dans Paramètres → Système) et suivez les écrans : ni clavier, ni
souris.

1. Choisissez le disque. Seuls les disques internes du PC sont proposés ; Windows et les disques chiffrés sont signalés.
2. Tout ce qui se trouve sur ce disque est effacé : la console vous demande de confirmer que vous avez compris.
3. Maintenez {A} trois secondes pour commencer.
4. Quand c’est terminé, retirez la clé, puis redémarrez.

![Le choix du disque.](user-guide-stick/03-disks.png)

![Maintenez A trois secondes pour commencer.](user-guide-stick/05-confirm-holding.png)

Le dual boot n’est actuellement pas pris en charge.

## Le premier démarrage

La console trouve la manette, puis demande la langue, le réseau et le fuseau horaire. Sans internet, choisissez **Pas
maintenant : configurer plus tard** : les jeux sur disques et les jeux sans DRM fonctionnent quand même.

![La langue : le clavier la suit.](user-guide-first-start/01-language.png)

![Le réseau, pour Steam, le streaming et les mises à jour.](user-guide-first-start/03-network.png)

![Le fuseau horaire.](user-guide-first-start/06-time-suggested.png)

Pour taper un mot de passe ou un nom, la console ouvre son propre clavier à l’écran, qui s’utilise avec la manette.

## Accueil

L’accueil est l’endroit où la console démarre et où {Home} vous ramène.

![L’accueil.](user-guide-console/01-home.png)

### Le jeu en haut

La grande carte en haut montre le dernier jeu auquel vous avez joué, prêt à démarrer : **Jouer** le lance, **Détails**
montre combien de temps vous y avez joué, où il se trouve et plus encore. Quand un jeu ou une appli est ouvert, la carte
le montre à la place : **Reprendre** vous y ramène, **Fermer** le ferme.

### Joués récemment et tous vos jeux

Sous la carte se trouvent les derniers jeux auxquels vous avez joué, jeux Steam et jeux locaux ensemble. {A} lance un
jeu, {X} montre ses détails, {Menu} ses options. **Tous les jeux**, au bout de la rangée, ouvre la Bibliothèque.

### Applis

À droite se trouvent vos applis : Vidéos, Musique, Steam et les applis de streaming. Avec plus de six applis, la dernière
place devient **Toutes les applis**, qui ouvre la section Applis.

### Notifications

La cloche dans la barre du haut montre les notifications : un téléchargement terminé, un disque branché, une mise à jour.
{Y} sur l’accueil ouvre leur liste.

### Le menu rapide

{B} sur l’accueil (et partout où il n’y a rien vers quoi revenir) ouvre le menu rapide : **Options d’alimentation**
(veille, redémarrer, éteindre) et **Commandes et fonctions**, qui montre ce que fait chaque bouton.

![Le menu rapide.](user-guide-console/02-quick-menu.png)

## Bibliothèque

La Bibliothèque contient tous les jeux de votre console : vos jeux Steam et les jeux de vos disques.

![La Bibliothèque.](library/01-library.png)

### Trouver un jeu

- {LT} et {RT} passent d’un filtre à l’autre : **Tous**, **Installés**, **Favoris**, **Steam** et **Locaux**.
- {Y} trie les jeux : **Joués récemment**, **Nom** ou **Les plus joués**.
- En haut à droite, vous voyez les disques et la place libre. Appuyez vers le haut depuis la première rangée, puis sur
  {A}, pour les voir tous.

![Les disques et leur place libre.](apps-disks-sort/ads-03-disks-window.png)

### Les détails et les options d’un jeu

{X} sur un jeu montre ses détails : d’où il vient, quand vous y avez joué pour la dernière fois et combien de temps, sur
quel disque il se trouve, où sont ses sauvegardes. {Menu} montre ses options : l’ajouter à vos favoris, changer son image
de couverture, le déplacer vers un autre disque, l’installer ou le désinstaller, et plus encore, selon le jeu.

![Les options d’un jeu.](home/06-options.png)

### Ajouter des jeux

**Ajouter des jeux**, la dernière place de la Bibliothèque, explique toutes les façons d’amener des jeux sur la
console : la boutique Steam, et le dossier des jeux sur un disque.

## Les jeux

### Les jeux Steam

Chaque jeu que vous possédez sur Steam est dans la Bibliothèque, installé ou non. {A} sur un jeu non installé demande
d’abord, puis Steam le télécharge ; sa couverture et les notifications de l’accueil montrent la progression, et une
notification vous dit quand il est prêt. La désinstallation se trouve dans les options du jeu. Steam lui-même doit
d’abord être installé (chapitre « Applis »).

Quand Steam est à l’écran, un appui court sur {Home} appartient à Steam (son menu) ; maintenez-le une seconde pour revenir
à la console.

![Installer un jeu Steam.](library-steam/06-install-question.png)

### Les jeux sur un disque

Les jeux sans boutique (les jeux sans DRM, comme ceux de GOG) vont dans un dossier appelé `Jeux` à la racine d’un disque ou
d’une clé USB, ou sur le disque de la console ; le dossier peut aussi s’appeler `Games` ou porter son nom dans une autre
langue de la console (`Giochi`, `Spiele`, `Juegos`). Un dossier par jeu, au nom du jeu, avec n’importe quoi dedans.

- **Les jeux prêts à jouer** démarrent tels quels, pour Linux ou pour Windows. Quand la console ne sait pas quel fichier
  lance un jeu, elle vous le demande une fois et s’en souvient.
- **Les jeux avec un installateur** : la console les installe toute seule, en arrière-plan, après vous avoir montré la
  licence du jeu.
- Un `cover.jpg` ou `cover.png` dans le dossier d’un jeu devient sa couverture.

### Les jeux Windows

Les jeux Windows fonctionnent sans Windows. La première fois qu’un jeu Windows est dans la Bibliothèque, la console
télécharge une seule fois ce qu’il faut pour les faire tourner (environ 650 Mo), quand elle est en ligne ; Paramètres →
Système montre la progression. D’ici là, un jeu Windows indique qu’il a besoin de ce téléchargement.

### Vos propres émulateurs

OwneetOS ne contient ni émulateur ni jeu, mais il rend les vôtres simples à utiliser. À la racine d’un disque, à côté du
dossier des jeux, créez un dossier appelé `Émulation`. Dedans, un dossier par console, nommé comme vous voulez, avec deux
dossiers à l’intérieur : `Émulateurs` avec l’émulateur, et `Jeux` avec les jeux de cette console. Chaque jeu apparaît
alors dans la Bibliothèque, et démarre avec son émulateur.

Quand la console ne sait pas comment un émulateur lance un jeu, les détails du jeu vous permettent de le choisir une fois
pour cette console. N’utilisez que des programmes en lesquels vous avez confiance, et des jeux auxquels vous avez le
droit de jouer.

![Un jeu de votre propre émulateur, avec ses détails.](emulators/emu-02-details.png)

### Le dossier Autres

Un dossier appelé `Autres` (ou portant son nom dans une autre langue de la console : `Other`, `Altro`, `Sonstiges`,
`Otro`) à la racine d’un disque contient tous les fichiers que vous voulez. OwneetOS ne gère pas ses fichiers lui-même. Le
programme d’émulation lit ses fichiers système dans le dossier Autres du disque de la console.

### La manette comme souris

Certaines fenêtres sont faites pour une souris. Avec un jeu ouvert, {Home} puis **Reprendre avec le pointeur** transforme
la manette en souris : le stick gauche déplace le pointeur, {A} clique, et vous pouvez taper du texte avec le clavier à
l’écran. Il se désactive tout seul quand une autre fenêtre prend l’écran.

![Reprendre avec le pointeur.](pointer/02-pointer-button.png)

## Applis

La section Applis contient toutes les applis de votre console : Vidéos et Musique, Steam, les applis de streaming et le
programme d’émulation. Vous y arrivez avec {LB} et {RB}, ou avec **Toutes les applis** sur l’accueil.

![La section Applis : chaque appli, ses filtres, les disques et le tri des applis.](apps-disks-sort/ads-01-section.png)

### Trouver une appli

- {LT} et {RT} passent d’un filtre à l’autre : **Toutes**, **Jeux**, **Médias**, **Locales** (elles fonctionnent sans
  internet) et **En ligne**. Chacun montre combien d’applis il contient.
- {Y} trie les applis : **Ordre par défaut**, **Nom** ou **Les plus utilisées**. La console retient votre choix.
- En haut à droite, vous voyez les disques et la place libre. Appuyez vers le haut depuis la première rangée, puis sur
  {A}, pour les voir tous.

![{Y} trie les applis.](apps-disks-sort/ads-04-sort-window.png)

### Installer une appli

Une appli pas encore installée est grisée, avec un signe de téléchargement. Choisissez-la avec {A} : la console vous dit
la place qu’elle prend et ce dont elle a besoin, puis **Installer**. La vignette montre la progression ; quand c’est
terminé, l’appli est prête.

![Installer Steam : sa place et ce dont il a besoin.](steam-optional/so-03-install-window.png)

Les vidéos protégées (dans certaines applis de streaming) ont besoin de Widevine de Google : la console vous demande
d’accepter les conditions de Google la première fois que vous ouvrez l’une de ces applis.

### Ouvrir et fermer les applis

{A} ouvre une appli. Une appli ouverte a un point vert sur sa vignette, et {A} vous y ramène. Pour revenir à la console
depuis une appli, appuyez sur {Home} ; dans Steam et dans le programme d’émulation, maintenez-le une seconde (un appui
court ouvre leur propre menu). Dans les applis de streaming, {View} montre ce que fait chaque bouton.

{Menu} sur la vignette de l’appli ouverte montre ses options : **Reprendre**, **Fermer** et, pour les applis que vous
avez installées, **Supprimer**. La fermeture demande d’abord, avec **Annuler** sélectionné, car ce qui est en cours
s’arrête.

![Les options de l’appli ouverte.](open-app-options/oa-04-tile-options.png)

### Steam

Une console neuve n’a pas Steam : installez-le depuis sa vignette comme n’importe quelle appli. À son premier démarrage,
Steam télécharge ses propres fichiers (environ 2,5 Go), il lui faut donc internet.

Pour le supprimer, fermez d’abord Steam, puis {Menu} sur sa vignette et **Supprimer** :

- **Supprimer, garder les jeux** garde vos jeux, vos sauvegardes et votre connexion : en réinstallant Steam, vous
  retrouvez tout.
- **Supprimer aussi les jeux** demande encore une fois, avec le nombre de jeux et la place : il efface les jeux sur
  chaque disque branché, et les sauvegardes qui ne sont pas dans le cloud de Steam.

![Supprimer Steam : garder les jeux, ou les supprimer aussi.](steam-optional/so-07-remove-window.png)

### Le programme d’émulation

**Émulation** est une appli avec sa propre interface, pour vos propres jeux d’autres consoles. Installez-la depuis sa
vignette ; elle trouve vos jeux sur les disques. Dans un jeu, un appui court sur {Home} ouvre son menu (sauvegardes,
options, quitter), et le maintenir une seconde ramène à la console.

## Vidéos et Musique

**Vidéos** et **Musique** lisent les fichiers de vos disques et clés USB : mettez-les dans un dossier appelé `Vidéos` ou
`Musique` à la racine d’un disque (ou `Films`, `Videos`, `Chansons`, `Movies`, `Music` et leurs noms dans les autres
langues). Tout ce qu’il contient compte, sous-dossiers compris.

### Vidéos

Vidéos montre les dossiers tels qu’ils sont, avec leurs images. **Reprendre la lecture**, en haut, ramène les vidéos que
vous avez commencées : {A} reprend là où vous vous êtes arrêté, et les options les relancent depuis le début.

![Vidéos.](media/02-videos-top.png)

### Musique

Musique a deux vues : **par dossier**, comme sur le disque, et **par artiste et album**, à partir des informations des
morceaux eux-mêmes.

![Musique par artiste.](media/13-artists.png)

### Le lecteur

| Bouton | Dans le lecteur |
|---|---|
| {A} | Pause / lecture |
| Croix gauche / droite | Reculer / avancer de 10 secondes |
| {LT} {RT} | Vidéo ou morceau précédent / suivant |
| {X} | La langue audio suivante |
| {Menu} | Sous-titres : désactivés, puis chaque langue |
| {Y} | Lire la vidéo suivante toute seule, activé ou non |
| {B} | Retour à la liste (la position est gardée) |
| {View} | Ce que fait chaque bouton |

L’audio et les sous-titres que vous choisissez deviennent les préférés pour toutes les vidéos. {Home} vous ramène à la
console pendant que la musique continue ; la carte en haut de l’accueil montre ce qui est en cours.

![L’accueil pendant la lecture d’une vidéo.](media-player/03-home-hero.png)

## Disques et clés USB

La console utilise chaque disque et chaque clé USB que vous branchez : leurs jeux, vidéos et musiques apparaissent tout
seuls.

### Brancher un disque avec des jeux

Quand vous branchez un disque USB avec des jeux (ou des vidéos, de la musique, ou un dossier Autres), la console
demande : **Jouer d’ici**, ou **Copier sur la console**. La copie vous laisse choisir ce qu’il faut copier et s’il faut
supprimer l’original du disque USB une fois sa copie vérifiée ; puis vous choisissez le disque de destination. Les
fichiers de même nom posent la question une fois : garder les deux, ou les remplacer.

![Un disque USB avec des jeux.](emulators-move/emum-12-plugged.png)

![Ce qu’il faut copier, et ce qu’il faut supprimer du disque USB.](emulators-move/emum-13-what-to-copy.png)

### Déplacer un jeu vers un autre disque

{Menu} sur un jeu, puis **Déplacer vers un autre disque** : la copie est vérifiée avant que l’original ne parte. Une
copie continue derrière sa fenêtre : {Home} vous laisse utiliser la console pendant ce temps.

![Déplacer un jeu.](emulators-move/emum-02-disks.png)

### Préparer un disque pour les jeux

Paramètres → Stockage → **Préparer pour les jeux** fait d’un disque un disque pour la console : tout ce qu’il contient
est effacé, puis la console l’utilise pour les jeux et les médias, et Windows et Mac ne peuvent plus le lire.

### Gestionnaire de fichiers

Paramètres → Avancé → **Gestionnaire de fichiers** montre les fichiers des disques : les dossiers des jeux, leurs
sauvegardes, les dossiers Autres. Vous pouvez effacer ce qui ne sert pas ; la console demande d’abord.

![Le gestionnaire de fichiers.](file-manager/02-places.png)

### Retirer un disque en toute sécurité

Avant de débrancher un disque ou une clé USB, allez dans Paramètres → Avancé → **Retirer un disque en toute sécurité** et
choisissez-le : une notification vous dit quand vous pouvez le débrancher. Un disque avec l’un de ses jeux ouvert, ou
avec une copie en cours, peut être retiré une fois qu’ils sont terminés.

![Retirer un disque en toute sécurité.](remove-disk/rd-02-which-disk.png)

## Paramètres

Les Paramètres ont une page par sujet : choisissez-le à gauche, puis ses réglages à droite.

### Réseau

Les réseaux Wi-Fi à proximité, avec leur signal ; choisissez-en un et tapez son mot de passe avec le clavier à l’écran.
Un câble réseau fonctionne tout seul.

![Réseau.](user-guide-settings/01-network.png)

### Manettes et Bluetooth

Les manettes connectées, avec leur batterie. **Associer une nouvelle manette** ajoute une manette Bluetooth : mettez-la
d’abord en mode d’association.

![Manettes et Bluetooth.](user-guide-settings/02-controllers.png)

### Son

Où va le son, son volume, et les sons de la console elle-même.

### Écran

L’écran que la console utilise quand il y en a plusieurs, sa résolution, sa fréquence de rafraîchissement et sa
luminosité. Un changement vous demande de le garder : sans réponse, le réglage précédent revient.

![Écran.](user-guide-settings/04-display.png)

### Apparence

La palette de couleurs, la taille du texte, les boutons dessinés dans les indications (Xbox, PlayStation, Nintendo, ou
automatique) et moins d’animations.

![Apparence.](user-guide-settings/05-appearance.png)

### Langue

La langue de la console, la disposition du clavier, le fuseau horaire, la date et l’heure.

### Stockage

Les disques de la console, et **Préparer pour les jeux** (chapitre « Disques et clés USB »).

### Système

La version d’OwneetOS, les mises à jour (chapitre « Mises à jour »), les options d’alimentation, les jeux Windows, les
crédits et les licences.

### Avancé

Le gestionnaire de fichiers et **Retirer un disque en toute sécurité** (chapitre « Disques et clés USB »).

## Mises à jour

### Mettre à jour OwneetOS

La console cherche les mises à jour d’elle-même et vous prévient ; vous les installez dans Paramètres → Système quand vous
voulez : **Télécharger et installer**, puis **Redémarrer maintenant**. **Nouveautés** vous dit ce qui change.

![Une mise à jour est disponible.](system-update/03-available.png)

### Si une mise à jour ne fonctionne pas

Si la console ne démarre pas bien après une mise à jour, elle revient d’elle-même à la version précédente et vous
prévient.

### Revenir en arrière

**Revenir à la version précédente** remet la version que vous aviez avant la dernière mise à jour. **Autres versions**
vous permet de revenir à n’importe quelle version publiée. Vos jeux, sauvegardes et profils restent tels quels : ils ne
reviennent pas en arrière.

![Choisir une autre version.](system-update-versions/03-list.png)

## Problèmes et réponses

### La clé n’apparaît pas dans le menu de démarrage

Essayez un autre port USB (sur un PC de bureau, un à l’arrière) ; dans les réglages du firmware, désactivez Fast Boot et
passez de Legacy / CSM à UEFI ; en dernier recours, réécrivez la clé.

### Un message sur Secure Boot ou une violation de sécurité

Secure Boot est encore activé : désactivez-le dans les réglages du firmware (chapitre « Installer OwneetOS »).

### Le PC démarre directement Windows

Appuyez sur la touche plus tôt et plus de fois, ou utilisez le démarrage avancé de Windows.

### Un écran noir après le logo

Sur un PC de bureau avec une carte graphique, branchez l’écran sur la carte, pas sur la carte mère ; puis attendez une
minute.

### L’installateur ne montre pas mon disque

Il ne montre que les disques internes du PC de 32 Go ou plus : jamais les disques USB.

### Autre chose

Dites-le-nous sur GitHub : github.com/fancy-dino/OwneetOS/issues.
