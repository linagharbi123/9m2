# Recréer Seulement le Client ID iOS (Garder le Web)

## ✅ Oui, vous pouvez supprimer seulement le Client ID iOS

Vous gardez le Client ID Web existant : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com`

## 📋 Étapes

### Étape 1 : Supprimer le Client ID iOS dans Google Cloud Console

1. Allez sur [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials?project=e-learning-1727876602993)
2. Trouvez le **Client ID iOS** : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
3. Cliquez dessus pour l'ouvrir
4. Cliquez sur **"DELETE"** en haut à droite
5. Confirmez la suppression

### Étape 2 : Créer un Nouveau Client ID iOS

1. Dans Google Cloud Console, allez dans **APIs & Services** > **Credentials**
2. Cliquez sur **"+ CREATE CREDENTIALS"** > **"OAuth client ID"**
3. Sélectionnez **"iOS"**
4. Donnez-lui un nom : `neufMetreCarre iOS Client (nouveau)`
5. **Bundle ID** : `coffee.9m2.auth` (exactement celui-ci, sans espaces)
6. Cliquez sur **"Create"**
7. **Copiez le nouveau Client ID** qui s'affiche
   - Format : `xxxxx-xxxxx.apps.googleusercontent.com`
   - Exemple : `641148541518-abc123def456.apps.googleusercontent.com`

### Étape 3 : Extraire l'ID pour l'URL Scheme

Le Client ID iOS a ce format : `641148541518-abc123def456.apps.googleusercontent.com`

Pour l'URL scheme, vous avez besoin seulement de : `641148541518-abc123def456`

**Exemple** :
- Client ID : `641148541518-abc123def456.apps.googleusercontent.com`
- URL Scheme : `com.googleusercontent.apps.641148541518-abc123def456`

### Étape 4 : Mettre à Jour Info.plist

1. Ouvrez `ios/Runner/Info.plist` dans Xcode
2. Trouvez la clé `GIDClientID` (ligne ~25)
3. Remplacez par le nouveau Client ID iOS complet :
   ```xml
   <key>GIDClientID</key>
   <string>VOTRE_NOUVEAU_CLIENT_ID_IOS_COMPLET.apps.googleusercontent.com</string>
   ```
   Exemple :
   ```xml
   <key>GIDClientID</key>
   <string>641148541518-abc123def456.apps.googleusercontent.com</string>
   ```

4. Trouvez `CFBundleURLSchemes` (ligne ~32)
5. Remplacez par le nouveau URL scheme :
   ```xml
   <key>CFBundleURLSchemes</key>
   <array>
       <string>com.googleusercontent.apps.641148541518-abc123def456</string>
       <string>641148541518-abc123def456</string>
   </array>
   ```
   
   ⚠️ **Important** : 
   - Utilisez seulement la partie avant `.apps.googleusercontent.com`
   - Pour `com.googleusercontent.apps.XXXXX`, utilisez le format inversé

### Étape 5 : Vérifier que le Code Flutter est Correct

Le code Flutter utilise déjà le bon Client ID Web, donc **rien à changer** dans `lib/screens/register_screen.dart` :

```dart
static const String? _googleServerClientId = '641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com';
```

✅ **C'est déjà correct, ne changez rien !**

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

## ✅ Configuration Finale

- **Client ID iOS** : Nouveau (celui que vous venez de créer)
- **Client ID Web (serverClientId)** : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com` ✅ (inchangé)
- **Bundle ID** : `coffee.9m2.auth` ✅ (inchangé)

## ⚠️ Points Importants

1. **Attendez 2-3 minutes** après avoir créé le nouveau Client ID iOS pour que la propagation se fasse
2. **Testez sur un appareil physique** pour être sûr que ça fonctionne
3. **Vérifiez que le Bundle ID** dans le nouveau Client ID iOS est exactement `coffee.9m2.auth`
4. **Ne modifiez PAS** le Client ID Web dans le code Flutter

## 🔍 Vérification

Après avoir tout configuré, vérifiez :

1. ✅ `Info.plist` contient le nouveau `GIDClientID`
2. ✅ `Info.plist` contient le nouveau `CFBundleURLSchemes`
3. ✅ Le code Flutter utilise toujours le Client ID Web existant
4. ✅ Le Bundle ID dans Google Cloud Console = `coffee.9m2.auth`

## 💡 Si ça ne fonctionne toujours pas

1. Vérifiez les logs Xcode pour des erreurs
2. Vérifiez que le nouveau Client ID iOS est actif dans Google Cloud Console
3. Attendez encore quelques minutes (propagation peut prendre jusqu'à 10 minutes)
4. Testez sur un appareil physique (pas simulateur)
