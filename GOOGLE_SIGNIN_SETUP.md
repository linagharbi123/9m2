# Configuration Google Sign-In pour iOS - Guide Complet

## Problème Actuel
L'erreur **"Missing required parameter: redirect_uri"** (Error 400: invalid_request) se produit lors de la connexion Google sur iOS.

## Solution : Créer un Client ID Web

Pour iOS avec Google Sign-In via Flutter, vous **devez** créer un Client ID de type **"Web application"** dans Google Cloud Console et l'utiliser comme `serverClientId`.

### Étapes Détaillées

#### 1. Accéder à Google Cloud Console
1. Allez sur [Google Cloud Console](https://console.cloud.google.com/)
2. Sélectionnez votre projet : **`e-learning-1727876602993`**
3. Dans le menu de gauche, allez dans **APIs & Services** > **Credentials**

#### 2. Créer un nouveau Client ID Web
1. Cliquez sur **"+ CREATE CREDENTIALS"** > **"OAuth client ID"**
2. Si c'est la première fois, vous devrez peut-être configurer l'écran de consentement OAuth (suivez les instructions)
3. Sélectionnez **"Web application"** (⚠️ **PAS** iOS, mais Web application)
4. Donnez-lui un nom : `neufMetreCarre Web Client for iOS`
5. Dans **"Authorized redirect URIs"**, ajoutez **EXACTEMENT** :
   ```
   com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/
   ```
   ⚠️ **Important** : 
   - Notez les deux-points (`:`) à la fin
   - Pas d'espace avant ou après
   - Copiez exactement cette ligne
6. Cliquez sur **"Create"**

#### 3. Copier le Client ID Web
- Après création, vous verrez un nouveau Client ID au format : `xxxxx.apps.googleusercontent.com`
- **Copiez ce Client ID complet** (exemple : `641148541518-xxxxxxxxxxxxx.apps.googleusercontent.com`)

#### 4. Configurer dans le Code Flutter
1. Ouvrez le fichier : `lib/screens/register_screen.dart`
2. Trouvez la constante `_googleServerClientId` (ligne ~30)
3. Remplacez `null` par votre Client ID Web entre guillemets :
   ```dart
   static const String? _googleServerClientId = 'VOTRE_CLIENT_ID_WEB_ICI.apps.googleusercontent.com';
   ```
   Exemple :
   ```dart
   static const String? _googleServerClientId = '641148541518-xxxxxxxxxxxxx.apps.googleusercontent.com';
   ```

#### 5. Nettoyer et Reconstruire
```bash
flutter clean
flutter pub get
flutter run
```

## Vérification

Après avoir configuré le `serverClientId` :
1. ✅ Le code devrait compiler sans erreur
2. ✅ Lors du lancement de l'app, vous devriez voir dans les logs : `serverClientId configuré: ...`
3. ✅ La connexion Google devrait fonctionner sans l'erreur "Missing required parameter: redirect_uri"

## Pourquoi cette Solution Fonctionne

- Le `serverClientId` (Client ID Web) est utilisé pour obtenir un **ID token** qui peut être vérifié côté serveur
- Pour iOS, Google Sign-In nécessite ce paramètre pour gérer correctement le `redirect_uri`
- Le Client ID iOS (`641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`) reste dans `Info.plist` pour l'authentification native
- Le Client ID Web est utilisé dans le code Flutter comme `serverClientId` pour l'échange de tokens

## Configuration Actuelle

- **Bundle ID iOS** : `coffee.9m2.auth`
- **Client ID iOS** : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- **URL Scheme** : `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- **Project ID** : `e-learning-1727876602993`

## Dépannage

### L'erreur persiste après configuration
1. Vérifiez que le Client ID Web est correctement copié (format : `xxxxx.apps.googleusercontent.com`)
2. Vérifiez que le redirect URI est exactement : `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/`
3. Attendez 2-3 minutes après avoir créé le Client ID Web (propagation)
4. Nettoyez complètement le projet : `flutter clean && flutter pub get`
5. Supprimez l'app de l'appareil et réinstallez-la

### Le Client ID Web n'apparaît pas dans Google Cloud Console
- Assurez-vous d'avoir sélectionné le bon projet (`e-learning-1727876602993`)
- Vérifiez que vous avez les permissions nécessaires sur le projet
- Essayez de rafraîchir la page

### Comment trouver le Client ID Web après création
1. Allez dans **APIs & Services** > **Credentials**
2. Cherchez le Client ID avec le nom `neufMetreCarre Web Client for iOS`
3. Cliquez dessus pour voir les détails
4. Le Client ID est affiché en haut de la page

## Support

Si le problème persiste après avoir suivi toutes ces étapes :
1. Vérifiez les logs Flutter pour des messages d'erreur spécifiques
2. Vérifiez les logs Xcode pour des erreurs natives
3. Assurez-vous que le Bundle ID dans Google Cloud Console correspond exactement à `coffee.9m2.auth`
