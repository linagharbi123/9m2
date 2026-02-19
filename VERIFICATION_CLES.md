# Vérification des Clés Publiques et Secrètes

## 📋 Récapitulatif des Clés Configurées

### 🔵 iOS - Configuration Google Sign-In

#### Client ID iOS (Info.plist)
- **Fichier** : `ios/Runner/Info.plist`
- **Clé** : `GIDClientID`
- **Valeur** : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- **URL Scheme** : `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- **Bundle ID** : `coffee.9m2.auth`

#### Firebase API Key (GoogleService-Info.plist)
- **Fichier** : `ios/Runner/GoogleService-Info.plist`
- **Clé** : `API_KEY`
- **Valeur** : `AIzaSyDKVyW1W7FOxuAkrs86ooC8up0fEWFkrUo`
- **GOOGLE_APP_ID** : `1:270776207159:ios:f7cb32348347ad94a3fcb2`
- **PROJECT_ID** : `e-learning-1727876602993`
- **GCM_SENDER_ID** : `270776207159`

### 🟢 Android - Configuration

#### Firebase API Key (google-services.json)
- **Fichier** : `android/app/google-services.json`
- **Clé** : `api_key.current_key`
- **Valeur** : `AIzaSyDgzeh_eDdY9AFc_LWQTR7DuM6tuJ2O_LE`
- **Package Name** : `com.example.neuf_metre_carre`
- **PROJECT_ID** : `e-learning-1727876602993`

### 🌐 Web - Client ID Web (serverClientId)

#### Configuration dans le Code Flutter
- **Fichier** : `lib/screens/register_screen.dart`
- **Constante** : `_googleServerClientId`
- **Valeur** : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com`
- **Usage** : Utilisé comme `serverClientId` pour Google Sign-In sur iOS

## ✅ Vérifications à Effectuer dans Google Cloud Console

### 1. Client ID iOS
- **URL** : [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials?project=e-learning-1727876602993)
- **Client ID** : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- **Vérifier** :
  - ✅ Type : "Client ID for iOS"
  - ✅ Bundle ID : `coffee.9m2.auth`
  - ✅ Client ID correspond à celui dans `Info.plist`

### 2. Client ID Web
- **Client ID** : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com`
- **Vérifier** :
  - ✅ Type : "Client ID for Web application"
  - ✅ Nom : `coffee` (ou similaire)
  - ✅ Authorized redirect URIs contient les URIs backend :
    - `http://127.0.0.1:8000/connect/google/check`
    - `https://9m2.coffee/connect/google/check`
    - `https://www.9m2.coffee/connect/google/check`

### 3. Firebase Project
- **Project ID** : `e-learning-1727876602993`
- **Vérifier** :
  - ✅ Les API Keys iOS et Android sont actives
  - ✅ Google Sign-In API est activée
  - ✅ Les applications iOS et Android sont enregistrées

## 🔍 Comment Vérifier dans Google Cloud Console

### Étapes :
1. Allez sur [Google Cloud Console](https://console.cloud.google.com/)
2. Sélectionnez le projet : **`e-learning-1727876602993`**
3. Allez dans **APIs & Services** > **Credentials**
4. Vérifiez chaque Client ID :
   - Cliquez sur chaque Client ID pour voir les détails
   - Vérifiez le Bundle ID (pour iOS)
   - Vérifiez les redirect URIs (pour Web)

## ⚠️ Notes Importantes

1. **Client Secret** : Les Client IDs iOS n'ont pas de secret (c'est normal)
2. **Client Secret Web** : Le Client ID Web a un secret, mais il n'est pas nécessaire dans le code Flutter (seul le Client ID est utilisé comme `serverClientId`)
3. **API Keys** : Les API Keys Firebase sont publiques et peuvent être exposées dans le code (c'est normal pour les apps mobiles)
4. **Sécurité** : 
   - Les API Keys sont limitées par domaine/Bundle ID dans Google Cloud Console
   - Ne partagez jamais les secrets de Client ID Web publiquement
   - Les secrets ne doivent jamais être dans le code source

## 📝 Configuration Actuelle dans le Code

### register_screen.dart
```dart
static const String? _googleServerClientId = '641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com';
```

### Info.plist (iOS)
```xml
<key>GIDClientID</key>
<string>641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t</string>
```

### GoogleService-Info.plist (iOS)
```xml
<key>API_KEY</key>
<string>AIzaSyDKVyW1W7FOxuAkrs86ooC8up0fEWFkrUo</string>
```

## 🔗 Liens Utiles

- [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials?project=e-learning-1727876602993)
- [Firebase Console](https://console.firebase.google.com/project/e-learning-1727876602993)
- [OAuth 2.0 Playground](https://developers.google.com/oauthplayground/)
