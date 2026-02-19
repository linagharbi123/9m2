# Dépannage : Interface Google Sign-In ne s'affiche pas sur iOS

## 🔍 Problème
L'interface Google Sign-In ne s'affiche pas lorsque vous cliquez sur "Continue with Google".

## ✅ Vérifications à Effectuer

### 1. Vérifier GoogleService-Info.plist dans Xcode

**Problème le plus courant** : Le fichier `GoogleService-Info.plist` n'est pas correctement ajouté au projet Xcode.

#### Étapes :
1. Ouvrez le projet dans **Xcode** :
   ```bash
   open ios/Runner.xcworkspace
   ```
   ⚠️ **Important** : Utilisez `.xcworkspace` et **PAS** `.xcodeproj`

2. Dans Xcode, vérifiez que `GoogleService-Info.plist` est dans le projet :
   - Ouvrez le navigateur de fichiers (panneau de gauche)
   - Cherchez `GoogleService-Info.plist` dans le dossier `Runner`
   - Vérifiez qu'il a une coche bleue (il est ajouté au target)

3. Si le fichier n'est **PAS** dans le projet :
   - Faites un clic droit sur le dossier `Runner`
   - Sélectionnez "Add Files to Runner..."
   - Naviguez vers `ios/Runner/GoogleService-Info.plist`
   - ✅ Cochez "Copy items if needed"
   - ✅ Cochez "Add to targets: Runner"
   - Cliquez sur "Add"

4. Si le fichier est présent mais sans coche bleue :
   - Sélectionnez le fichier `GoogleService-Info.plist`
   - Dans l'onglet "File Inspector" (panneau de droite)
   - Sous "Target Membership", cochez **"Runner"**

### 2. Vérifier l'URL Scheme dans Info.plist

Vérifiez que l'URL scheme est correctement configuré :

1. Dans Xcode, ouvrez `Info.plist`
2. Cherchez la section `CFBundleURLTypes`
3. Vérifiez qu'elle contient :
   ```xml
   <key>CFBundleURLSchemes</key>
   <array>
       <string>com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t</string>
       <string>641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t</string>
   </array>
   ```

### 3. Vérifier le Bundle ID

1. Dans Xcode, sélectionnez le projet `Runner` dans le navigateur
2. Sélectionnez le target `Runner`
3. Allez dans l'onglet "Signing & Capabilities"
4. Vérifiez que le **Bundle Identifier** est : `coffee.9m2.auth`
5. Vérifiez que le Bundle ID correspond à celui dans Google Cloud Console

### 4. Nettoyer et Reconstruire

```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter clean
flutter pub get
flutter run
```

### 5. Vérifier les Logs Xcode

1. Ouvrez Xcode
2. Connectez votre appareil iOS ou lancez le simulateur
3. Allez dans **View** > **Debug Area** > **Show Debug Area** (ou `Cmd + Shift + Y`)
4. Lancez l'app depuis Xcode (pas depuis Flutter)
5. Cliquez sur "Continue with Google"
6. Regardez les logs Xcode pour des erreurs comme :
   - `GoogleService-Info.plist not found`
   - `Invalid client ID`
   - `URL scheme not registered`

### 6. Vérifier la Configuration du Client ID

Dans `Info.plist`, vérifiez que `GIDClientID` correspond au Client ID iOS :

```xml
<key>GIDClientID</key>
<string>641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t</string>
```

### 7. Tester avec un Appareil Physique

Parfois, le simulateur iOS a des problèmes avec Google Sign-In. Testez sur un **appareil physique** :

1. Connectez votre iPhone/iPad
2. Dans Xcode, sélectionnez votre appareil comme destination
3. Lancez l'app
4. Testez la connexion Google

### 8. Vérifier les Permissions Internet

Vérifiez que l'app a accès à Internet :

1. Dans Xcode, ouvrez `Info.plist`
2. Vérifiez que `NSAppTransportSecurity` permet les connexions :
   ```xml
   <key>NSAppTransportSecurity</key>
   <dict>
       <key>NSAllowsArbitraryLoads</key>
       <true/>
   </dict>
   ```

## 🔧 Solutions Spécifiques

### Solution 1 : Réinstaller les Pods

```bash
cd ios
pod deintegrate
pod install
cd ..
flutter clean
flutter pub get
flutter run
```

### Solution 2 : Vérifier la Version de google_sign_in

Dans `pubspec.yaml`, vérifiez que vous avez :
```yaml
google_sign_in: ^6.2.1
```

Puis :
```bash
flutter pub upgrade google_sign_in
```

### Solution 3 : Vérifier le Minimum iOS Deployment Target

1. Dans Xcode, sélectionnez le projet
2. Allez dans "Build Settings"
3. Cherchez "iOS Deployment Target"
4. Assurez-vous qu'il est au moins **iOS 12.0** ou supérieur

## 📱 Test Rapide

Pour tester si le problème vient de la configuration :

1. Créez un nouveau projet Flutter minimal
2. Ajoutez `google_sign_in` dans `pubspec.yaml`
3. Configurez Google Sign-In avec les mêmes clés
4. Testez si l'interface s'affiche

Si ça fonctionne dans le projet minimal, le problème est dans la configuration de votre projet actuel.

## 🐛 Logs à Surveiller

Quand vous testez, surveillez ces messages dans les logs :

- ✅ `serverClientId configuré` - Le serverClientId est bien configuré
- ❌ `GoogleService-Info.plist not found` - Le fichier n'est pas dans le projet
- ❌ `Invalid client ID` - Le Client ID ne correspond pas
- ❌ `URL scheme not registered` - L'URL scheme n'est pas configuré

## 📞 Si Rien ne Fonctionne

1. Vérifiez les logs Xcode complets
2. Vérifiez que Google Sign-In API est activée dans Google Cloud Console
3. Vérifiez que le Client ID iOS est actif dans Google Cloud Console
4. Essayez de créer un nouveau Client ID iOS dans Google Cloud Console
