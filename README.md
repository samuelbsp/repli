# Repli

Une petite app native macOS pour cacher des icônes de la barre de menus sans
quitter les apps. Swift + AppKit, aucune dépendance externe.

## Lancer l’app

L’app compilée se trouve dans **`build/Repli.app`**. Double-clique dessus.
Pour la garder, quitte Repli, déplace-la dans **Applications**, puis rouvre-la.

Repli reste dans la barre de menus et n’ajoute pas d’icône au Dock.

## Choisir les icônes à cacher

1. Maintiens **⌘** et glisse les icônes à masquer **à gauche du séparateur `│`**.
2. Garde le bouton de Repli **à droite du séparateur**.
3. Clique sur le bouton de Repli pour replier ou révéler les icônes.

```text
  À cacher           Toujours visibles
  ☁  ♫  ⚡   │   ›   Wi-Fi  Batterie
             ↑   ↑
       séparateur Repli
```

Quand les icônes sont masquées, le bouton de Repli affiche **`•••`**.
Un clic les fait réapparaître à leur place dans la barre de menus.

**Clic droit** sur Repli pour :

- afficher ou masquer les icônes ;
- retrouver le guide et réorganiser la barre ;
- choisir de masquer les icônes au démarrage de Repli ;
- activer, au choix, le lancement à l’ouverture de session ;
- quitter Repli, ce qui révèle les icônes.

Rouvrir `Repli.app` permet aussi de retrouver le guide et les icônes.

## Léger et local

- Pas d’Electron, de serveur, de téléchargement ni de dépendance tierce.
- Pas de permission d’accessibilité ou d’enregistrement d’écran.
- Pas de surveillance des autres apps ni de minuteur périodique.
- Les autres apps continuent de fonctionner normalement.
- Réglages enregistrés localement avec les préférences macOS.
- Le démarrage automatique reste désactivé tant que tu ne l’actives pas.

## Limites à connaître

macOS ne propose pas d’API publique pour masquer individuellement les icônes
des autres apps. Repli agrandit un séparateur et repousse hors écran les icônes
placées à sa gauche. Il ne ferme, ne suspend et ne modifie aucune autre app.

- La sélection se fait par **position**, avec ⌘ + glisser, pas par une liste d’apps.
- Les icônes se révèlent dans la **barre de menus**, pas dans un panneau séparé.
- L’encoche et les menus de l’app active peuvent limiter l’espace disponible.
  Dans ce cas, réduis le nombre d’icônes toujours visibles, passe sur une app
  avec moins de menus, ou utilise un écran externe.
- Certains éléments système ne sont pas déplaçables.
- Les nouvelles icônes peuvent nécessiter un placement manuel.
- Après une sortie de veille ou un changement d’écran, Repli révèle les icônes
  par sécurité. Clique pour les masquer à nouveau.
- Repli refuse de masquer si le séparateur risque de cacher son propre bouton.

Cette version vise **macOS 13 ou ultérieur**. La compilation locale produit
un binaire pour l’architecture du Mac qui la construit.

## Développement

Les outils de ligne de commande Xcode suffisent :

```sh
xcode-select --install  # Seulement s’ils ne sont pas déjà installés.
bash build.sh
open build/Repli.app
```

Validation :

```sh
bash test.sh
build/Repli.app/Contents/MacOS/Repli --smoke-test
```

Le test de fumée crée temporairement ses propres éléments de barre de menus,
vérifie qu’une icône témoin disparaît puis réapparaît et que le bouton de Repli
reste accessible, puis quitte. Il ne déplace aucune icône d’une autre app et
n’active pas le démarrage automatique.

Les tests de logique sont autonomes : Xcode complet et XCTest ne sont pas
nécessaires.

Pour capturer uniquement la fenêtre de l’app pendant ce test :

```sh
build/Repli.app/Contents/MacOS/Repli --smoke-test --preview /chemin/repli.png
```

Le bundle est signé **ad hoc** pour un usage local. Il n’est pas notarié par
Apple. Une distribution sur d’autres Mac nécessiterait une signature
Developer ID et une notarisation.
