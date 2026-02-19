# Solution définitive pour l'erreur redirect_uri

## Problème
L'erreur "Missing required parameter: redirect_uri" persiste même après avoir corrigé le Bundle ID.

## Solution : Créer un Client ID Web

Pour iOS avec Google Sign-In via Flutter, il faut parfois créer un Client ID de type "Web application" en plus du Client ID iOS.

### Étapes :

1. **Dans Google Cloud Console**
   - Allez sur [Google Cloud Console](https://console.cloud.google.com/)
   - Sélectionnez votre projet : `e-learning-1727876602993`
   - Allez dans **APIs & Services** > **Credentials**

2. **Créer un nouveau Client ID Web**
   - Cliquez sur **"+ CREATE CREDENTIALS"** > **"OAuth client ID"**
   - Sélectionnez **"Web application"** (pas iOS)
   - Donnez-lui un nom : `neufMetreCarre Web Client for iOS`
   - Dans **"Authorized redirect URIs"**, ajoutez EXACTEMENT :
     ```
     com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/
     ```
   - **Important** : Notez les deux-points (`:`) à la fin, c'est crucial !
   - Cliquez sur **"Create"**

3. **Copier le Client ID Web**
   - Après création, vous verrez un nouveau Client ID (format : `xxxxx.apps.googleusercontent.com`)
   - **Copiez ce Client ID** - vous en aurez besoin

4. **Option A : Utiliser le Client ID Web comme serverClientId**
   - Dans votre code Flutter, modifiez l'initialisation de GoogleSignIn :
   ```dart
   _googleSignIn = GoogleSignIn(
     scopes: ['email', 'profile'],
     serverClientId: 'VOTRE_CLIENT_ID_WEB_ICI.apps.googleusercontent.com',
   );
   ```

5. **Option B : Garder le Client ID iOS et attendre la propagation**
   - Parfois, il faut attendre 5-10 minutes après les modifications
   - Vérifiez que le Bundle ID est bien `coffee.9m2.auth` dans Google Cloud Console
   - Nettoyez et reconstruisez l'app

## Vérification

Après avoir créé le Client ID Web et ajouté le `serverClientId` dans le code :
1. Nettoyez le projet : `flutter clean`
2. Reconstruisez : `flutter run`
3. Testez la connexion Google
4. L'erreur devrait disparaître

## Note importante

Le `serverClientId` est utilisé pour obtenir un ID token qui peut être vérifié côté serveur. Pour iOS, cela peut aussi résoudre les problèmes de redirect_uri.
