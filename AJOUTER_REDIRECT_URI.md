# Comment ajouter le redirect_uri dans Google Cloud Console

## Problème
L'erreur "Missing required parameter: redirect_uri" persiste même après avoir corrigé le Bundle ID.

## Solution : Ajouter le redirect_uri manuellement

### Étapes détaillées :

1. **Dans Google Cloud Console**
   - Allez sur [Google Cloud Console](https://console.cloud.google.com/)
   - Sélectionnez votre projet : `e-learning-1727876602993`
   - Allez dans **APIs & Services** > **Credentials**

2. **Trouvez votre Client ID iOS**
   - Cherchez le Client ID : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
   - Cliquez dessus pour l'éditer

3. **Important : Vérifiez le type de Client ID**
   - Si c'est un "Client ID for iOS", il n'y a **PAS** de section "Authorized redirect URIs" visible
   - Pour iOS, Google Sign-In utilise automatiquement l'URL scheme comme redirect_uri
   - Mais parfois, il faut créer un Client ID de type "Web application" à la place, ou en plus

4. **Solution alternative : Créer un Client ID Web**
   - Cliquez sur **"+ CREATE CREDENTIALS"** > **"OAuth client ID"**
   - Sélectionnez **"Web application"** (pas iOS)
   - Donnez-lui un nom : `neufMetreCarre Web Client`
   - Dans **"Authorized redirect URIs"**, ajoutez :
     ```
     com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/
     ```
   - Cliquez sur **"Create"**
   - **Copiez le nouveau Client ID** (il sera différent)

5. **OU : Utiliser le Client ID iOS existant avec configuration manuelle**
   - Si vous gardez le Client ID iOS, assurez-vous que :
     - Le Bundle ID est bien `coffee.9m2.auth`
     - L'URL scheme dans Info.plist correspond exactement
     - Attendez 5-10 minutes après les modifications

## Vérification dans votre code

Vérifiez que votre `Info.plist` contient bien :
- `GIDClientID` : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- `CFBundleURLSchemes` avec : `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`

## Note importante

Pour les applications iOS natives avec Google Sign-In, le redirect_uri est généralement géré automatiquement par l'URL scheme. Si l'erreur persiste, cela peut indiquer :
1. Un problème de synchronisation (attendez 5-10 minutes)
2. Un problème avec le Client ID lui-même
3. Le besoin de créer un Client ID Web en plus du Client ID iOS
