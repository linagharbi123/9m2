# Recréer Google Sign-In depuis Zéro

## ✅ Oui, vous pouvez supprimer et recréer complètement

## 📋 Étapes pour Supprimer et Recréer

### Étape 1 : Supprimer les Client IDs dans Google Cloud Console

1. Allez sur [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials?project=e-learning-1727876602993)
2. **Supprimez le Client ID iOS actuel** :
   - Trouvez : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
   - Cliquez dessus
   - Cliquez sur "DELETE"
   - Confirmez la suppression

3. **Optionnel : Supprimez aussi le Client ID Web** (si vous voulez tout recommencer) :
   - Trouvez : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com`
   - Cliquez dessus
   - Cliquez sur "DELETE"
   - ⚠️ **Attention** : Si vous supprimez celui-ci, vous devrez le recréer aussi

### Étape 2 : Créer un Nouveau Client ID iOS

1. Dans Google Cloud Console, allez dans **APIs & Services** > **Credentials**
2. Cliquez sur **"+ CREATE CREDENTIALS"** > **"OAuth client ID"**
3. Si c'est la première fois, configurez l'écran de consentement OAuth
4. Sélectionnez **"iOS"**
5. Donnez-lui un nom : `neufMetreCarre iOS Client`
6. **Bundle ID** : `coffee.9m2.auth` (exactement celui-ci)
7. Cliquez sur **"Create"**
8. **Copiez le nouveau Client ID** (format : `xxxxx-xxxxx.apps.googleusercontent.com`)

### Étape 3 : Créer un Nouveau Client ID Web (pour serverClientId)

1. Toujours dans **Credentials**, cliquez sur **"+ CREATE CREDENTIALS"** > **"OAuth client ID"**
2. Sélectionnez **"Web application"**
3. Donnez-lui un nom : `neufMetreCarre Web Client for iOS`
4. **Authorized redirect URIs** : Laissez vide pour l'instant (ou ajoutez vos URIs backend)
5. Cliquez sur **"Create"**
6. **Copiez le nouveau Client ID Web** (format : `xxxxx.apps.googleusercontent.com`)

### Étape 4 : Mettre à Jour le Code Flutter

1. Ouvrez `lib/screens/register_screen.dart`
2. Trouvez la ligne avec `_googleServerClientId`
3. Remplacez par le nouveau Client ID Web :
   ```dart
   static const String? _googleServerClientId = 'VOTRE_NOUVEAU_CLIENT_ID_WEB.apps.googleusercontent.com';
   ```

### Étape 5 : Mettre à Jour Info.plist

1. Ouvrez `ios/Runner/Info.plist` dans Xcode
2. Trouvez la clé `GIDClientID`
3. Remplacez par le nouveau Client ID iOS :
   ```xml
   <key>GIDClientID</key>
   <string>VOTRE_NOUVEAU_CLIENT_ID_IOS</string>
   ```

3. Trouvez `CFBundleURLSchemes`
4. Remplacez par le nouveau URL scheme :
   ```xml
   <key>CFBundleURLSchemes</key>
   <array>
       <string>com.googleusercontent.apps.VOTRE_NOUVEAU_CLIENT_ID_IOS</string>
       <string>VOTRE_NOUVEAU_CLIENT_ID_IOS</string>
   </array>
   ```
   
   ⚠️ **Important** : Pour l'URL scheme, utilisez le format :
   - Si votre Client ID est : `123456789-abc123def456.apps.googleusercontent.com`
   - L'URL scheme sera : `com.googleusercontent.apps.123456789-abc123def456`
   - (Enlevez `.apps.googleusercontent.com` et gardez seulement la partie avant)

### Étape 6 : Nettoyer et Reconstruire

```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter clean
flutter pub get
flutter run
```

## ⚠️ Points Importants

1. **Ne supprimez PAS GoogleService-Info.plist** - Ce fichier est pour Firebase, pas pour Google Sign-In
2. **Gardez le même Bundle ID** : `coffee.9m2.auth`
3. **Attendez 2-3 minutes** après avoir créé les nouveaux Client IDs pour que la propagation se fasse
4. **Testez sur un appareil physique** pour être sûr que ça fonctionne

## 🔄 Alternative : Garder l'Existant et Corriger

Si vous préférez ne pas tout supprimer, vous pouvez :
1. Garder les Client IDs existants
2. Vérifier qu'ils sont correctement configurés
3. Vérifier les logs Xcode pour trouver l'erreur exacte
4. Corriger seulement ce qui ne va pas

## ✅ Avantages de Recréer

- ✅ Configuration propre et fraîche
- ✅ Élimine les problèmes de configuration corrompue
- ✅ Vous pouvez suivre les étapes une par une
- ✅ Plus facile à déboguer

## ❌ Inconvénients

- ❌ Vous devrez reconfigurer tout
- ❌ Les anciens Client IDs seront perdus (mais vous pouvez les recréer)

## 💡 Recommandation

**OUI, recréez** si :
- Vous avez des doutes sur la configuration actuelle
- Vous voulez repartir sur une base propre
- Les logs Xcode ne montrent pas d'erreur claire

**NON, gardez l'existant** si :
- Vous pensez que c'est juste un petit problème de configuration
- Vous voulez d'abord essayer de corriger avec les logs Xcode
