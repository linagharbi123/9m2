# Guide de débogage Google Sign-In iOS

## Problème
L'application crash lors de l'appel à `_googleSignIn.signIn()` sur iOS.

## Étapes de diagnostic

### 1. Vérifier les logs Xcode
Ouvrez Xcode et regardez la console pour voir l'erreur native exacte :
- Ouvrez le projet dans Xcode : `open ios/Runner.xcworkspace`
- Lancez l'app depuis Xcode (pas depuis Flutter)
- Regardez la console Xcode pour les erreurs natives

### 2. Vérifier GoogleService-Info.plist
Assurez-vous que le fichier est correctement ajouté au projet Xcode :
- Ouvrez `ios/Runner.xcworkspace` dans Xcode
- Vérifiez que `GoogleService-Info.plist` est dans le projet (dans le navigateur de fichiers)
- Vérifiez qu'il est ajouté au target "Runner" (clic droit > "Add Files to Runner")

### 3. Vérifier le Bundle ID
Le Bundle ID doit correspondre à celui configuré dans Google Cloud Console :
- Vérifiez le Bundle ID dans Xcode : Target Runner > General > Bundle Identifier
- Vérifiez qu'il correspond au `BUNDLE_ID` dans `GoogleService-Info.plist`
- Vérifiez qu'il correspond à celui configuré dans Google Cloud Console

### 4. Vérifier l'URL Scheme
L'URL scheme dans `Info.plist` doit correspondre au Client ID iOS :
- Vérifiez `ios/Runner/Info.plist` > `CFBundleURLSchemes`
- Le format doit être : `com.googleusercontent.apps.{CLIENT_ID}`
- Vérifiez que ce Client ID existe dans Google Cloud Console

### 5. Nettoyer et reconstruire
```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter clean
flutter pub get
flutter run
```

### 6. Vérifier les dépendances CocoaPods
Assurez-vous que toutes les dépendances sont à jour :
```bash
cd ios
pod update
cd ..
```

### 7. Vérifier la configuration Google Cloud Console
- Allez sur [Google Cloud Console](https://console.cloud.google.com/)
- Vérifiez que l'application iOS est configurée avec le bon Bundle ID
- Vérifiez que le Client ID iOS correspond à l'URL scheme dans Info.plist
- Vérifiez que l'API Google Sign-In est activée

## Erreurs courantes

### "Missing required client_id"
- Vérifiez que `GoogleService-Info.plist` est correctement ajouté au projet
- Vérifiez que le fichier est dans le bon répertoire (`ios/Runner/`)

### "Invalid client"
- Vérifiez que le Client ID dans l'URL scheme correspond à celui dans Google Cloud Console
- Vérifiez que le Bundle ID correspond

### Crash silencieux
- Vérifiez les logs Xcode pour l'erreur native exacte
- Vérifiez que toutes les dépendances CocoaPods sont installées
- Essayez de nettoyer et reconstruire le projet

## Test alternatif
Si le problème persiste, essayez de configurer explicitement le client ID dans le code Dart :
```dart
_googleSignIn = GoogleSignIn(
  scopes: ['email', 'profile'],
  // Ajoutez votre client ID iOS ici si nécessaire
);
```
