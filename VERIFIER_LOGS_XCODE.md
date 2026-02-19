# Vérifier les Logs Xcode pour Google Sign-In

## ✅ Configuration Vérifiée

D'après votre capture d'écran :
- ✅ `GoogleService-Info.plist` est présent dans Xcode
- ✅ Toutes les clés sont correctement configurées
- ✅ `IS_SIGNIN_ENABLED` = `YES`
- ✅ `BUNDLE_ID` = `coffee.9m2.auth`
- ✅ Build réussi

## 🔍 Étapes pour Diagnostiquer le Problème

### 1. Vérifier les Logs Xcode

1. **Lancez l'app depuis Xcode** (pas depuis Flutter) :
   - Ouvrez `ios/Runner.xcworkspace` dans Xcode
   - Sélectionnez votre appareil/simulateur
   - Cliquez sur le bouton "Run" (▶️) ou `Cmd + R`

2. **Ouvrez la console de debug** :
   - Allez dans **View** > **Debug Area** > **Show Debug Area** (ou `Cmd + Shift + Y`)
   - La console devrait apparaître en bas de l'écran

3. **Testez la connexion Google** :
   - Dans l'app, cliquez sur "Continue with Google"
   - **Regardez immédiatement les logs Xcode**

4. **Cherchez ces messages dans les logs** :

   ✅ **Messages positifs** :
   - `Google Sign-In SDK initialized`
   - `Opening sign-in flow`
   - `Presenting sign-in view controller`

   ❌ **Messages d'erreur à surveiller** :
   - `GoogleService-Info.plist not found`
   - `Invalid client ID`
   - `URL scheme not registered`
   - `Error: The operation couldn't be completed`
   - `Error domain: com.google.GIDSignIn`

### 2. Vérifier le Target Membership

1. Dans Xcode, sélectionnez `GoogleService-Info.plist`
2. Ouvrez l'onglet **"File Inspector"** (panneau de droite, icône document)
3. Sous **"Target Membership"**, vérifiez que **"Runner"** est coché ✅

### 3. Vérifier les Warnings

Vous avez **2 warnings** dans Xcode. Vérifiez-les :

1. Cliquez sur l'icône d'avertissement (⚠️) en haut à droite
2. Lisez les warnings
3. Si un warning concerne `GoogleService-Info.plist` ou Google Sign-In, corrigez-le

### 4. Tester sur un Appareil Physique

Le simulateur iOS peut avoir des problèmes avec Google Sign-In :

1. Connectez votre iPhone/iPad
2. Dans Xcode, sélectionnez votre appareil comme destination
3. Lancez l'app sur l'appareil physique
4. Testez la connexion Google

### 5. Vérifier les Logs Flutter en Parallèle

Gardez aussi les logs Flutter ouverts :

```bash
flutter run
```

Quand vous cliquez sur "Continue with Google", vous devriez voir :
- `🔵 [DEBUG] Appel effectif de _googleSignIn.signIn()...`
- `🔵 [DEBUG] ⚠️ L'interface de connexion Google devrait s'afficher maintenant...`

Si vous voyez ces messages mais que l'interface ne s'affiche pas, le problème est côté iOS natif.

## 🐛 Problèmes Courants et Solutions

### Problème 1 : "GoogleService-Info.plist not found"

**Solution** :
1. Vérifiez que le fichier est dans `ios/Runner/GoogleService-Info.plist`
2. Vérifiez le Target Membership (voir étape 2 ci-dessus)
3. Nettoyez le build : `Product` > `Clean Build Folder` (`Cmd + Shift + K`)
4. Rebuild : `Product` > `Build` (`Cmd + B`)

### Problème 2 : "Invalid client ID"

**Solution** :
1. Vérifiez que `GIDClientID` dans `Info.plist` correspond au Client ID iOS dans Google Cloud Console
2. Vérifiez que le Client ID iOS est actif dans Google Cloud Console

### Problème 3 : "URL scheme not registered"

**Solution** :
1. Vérifiez que `CFBundleURLSchemes` dans `Info.plist` contient bien :
   - `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
   - `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`

### Problème 4 : L'interface s'affiche mais se ferme immédiatement

**Solution** :
1. Vérifiez les logs Xcode pour des erreurs spécifiques
2. Vérifiez que le `serverClientId` est correctement configuré dans le code
3. Vérifiez que Google Sign-In API est activée dans Google Cloud Console

## 📝 Checklist Complète

- [ ] `GoogleService-Info.plist` est dans le projet Xcode
- [ ] Target Membership "Runner" est coché pour `GoogleService-Info.plist`
- [ ] `GIDClientID` dans `Info.plist` correspond au Client ID iOS
- [ ] `CFBundleURLSchemes` contient les URL schemes corrects
- [ ] Bundle ID dans Xcode = `coffee.9m2.auth`
- [ ] Build réussi sans erreurs critiques
- [ ] Testé sur appareil physique (pas seulement simulateur)
- [ ] Logs Xcode vérifiés pour des erreurs
- [ ] Google Sign-In API activée dans Google Cloud Console

## 🔗 Liens Utiles

- [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials?project=e-learning-1727876602993)
- [Documentation Google Sign-In iOS](https://developers.google.com/identity/sign-in/ios)
