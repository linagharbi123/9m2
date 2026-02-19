# Guide pour voir les erreurs dans Xcode

## 1. Ouvrir le projet dans Xcode

Le projet Xcode devrait maintenant être ouvert. Si ce n'est pas le cas, exécutez :
```bash
open ios/Runner.xcworkspace
```

⚠️ **Important** : Utilisez `.xcworkspace` et non `.xcodeproj` (nécessaire pour CocoaPods)

## 2. Voir la console de débogage

### Méthode 1 : Console en bas de l'écran
1. Dans Xcode, en bas de l'écran, vous devriez voir une zone de console
2. Si elle n'est pas visible, appuyez sur `Cmd + Shift + Y` ou allez dans **View > Debug Area > Show Debug Area**
3. La console affichera tous les logs, y compris les erreurs natives

### Méthode 2 : Onglet "Report Navigator"
1. Cliquez sur l'icône de rapport (📊) dans la barre latérale gauche, ou appuyez sur `Cmd + 9`
2. Vous verrez tous les builds et leurs erreurs
3. Cliquez sur le dernier build pour voir les détails

## 3. Lancer l'app depuis Xcode

Pour voir les erreurs en temps réel :

1. **Sélectionnez un simulateur** :
   - En haut de Xcode, à côté du bouton "Run", cliquez sur le nom du simulateur
   - Choisissez un iPhone (ex: iPhone 15)

2. **Lancez l'app** :
   - Cliquez sur le bouton "Play" (▶️) en haut à gauche, ou appuyez sur `Cmd + R`
   - L'app va compiler et lancer

3. **Regardez la console** :
   - Pendant le lancement, regardez la console en bas
   - Toutes les erreurs natives s'afficheront ici

## 4. Filtrer les logs

Dans la console Xcode :
- Utilisez la barre de recherche en bas de la console pour filtrer
- Tapez "error" ou "crash" pour voir uniquement les erreurs
- Tapez "Google" pour voir les logs liés à Google Sign-In

## 5. Voir les crash reports

Si l'app crash :

1. **Dans la console**, cherchez des lignes qui commencent par :
   - `*** Terminating app due to uncaught exception`
   - `libc++abi: terminating`
   - `NSException`
   - `Assertion failed`

2. **Regardez la stack trace** qui suit l'erreur pour identifier où le crash se produit

## 6. Activer les breakpoints (optionnel)

Pour arrêter l'exécution à un point précis :

1. Cliquez dans la marge à gauche du code (à côté du numéro de ligne)
2. Un point bleu apparaît = breakpoint activé
3. Quand l'app atteint cette ligne, elle s'arrêtera
4. Vous pourrez voir les valeurs des variables dans le panneau de gauche

## 7. Exemple de ce qu'il faut chercher

Quand vous testez Google Sign-In, cherchez dans la console :

```
❌ Erreurs possibles :
- "Missing required client_id"
- "Invalid client"
- "GoogleService-Info.plist not found"
- "Bundle ID mismatch"
- "CFBundleURLSchemes not configured"
```

## 8. Capturer une capture d'écran

Pour partager l'erreur :
1. Faites une capture d'écran de la console Xcode (`Cmd + Shift + 4`)
2. Ou copiez le texte de l'erreur depuis la console

## Astuce : Console séparée

Pour une meilleure visibilité :
1. Allez dans **View > Debug Area > Activate Console**
2. Ou utilisez le raccourci `Cmd + Shift + C`

## Problèmes courants

### La console ne s'affiche pas
- Appuyez sur `Cmd + Shift + Y`
- Ou allez dans **View > Debug Area > Show Debug Area**

### Pas d'erreurs visibles
- Assurez-vous que l'app est lancée depuis Xcode (pas depuis Flutter)
- Vérifiez que vous regardez la bonne console (pas celle de Flutter)
- Essayez de nettoyer le build : **Product > Clean Build Folder** (`Cmd + Shift + K`)

### L'app ne se lance pas
- Vérifiez qu'un simulateur est sélectionné
- Vérifiez les erreurs de compilation dans le "Report Navigator" (`Cmd + 9`)
