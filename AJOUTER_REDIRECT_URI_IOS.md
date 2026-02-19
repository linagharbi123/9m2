# Ajouter le Redirect URI iOS dans Google Cloud Console

## ✅ Client ID Web déjà configuré

Vous avez déjà un Client ID Web : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com`

## ⚠️ Action Requise : Ajouter le Redirect URI iOS

Vous devez ajouter le redirect URI pour iOS dans votre Client ID Web existant.

### Étapes :

1. **Dans Google Cloud Console**
   - Allez sur [Google Cloud Console](https://console.cloud.google.com/)
   - Projet : `e-learning-1727876602993`
   - APIs & Services > Credentials
   - Cliquez sur votre Client ID Web : `coffee` (ou celui avec le Client ID `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a`)

2. **Dans la section "Authorized redirect URIs"**
   - Cliquez sur **"+ Add URI"**
   - Ajoutez **EXACTEMENT** cette URI (copiez-collez la ligne complète) :
     ```
     com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/
     ```
   - ⚠️ **Important** : 
     - L'URI doit être **COMPLÈTE** : `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/`
     - Notez les deux-points (`:/`) à la fin (pas juste `:`)
     - Pas d'espace avant ou après
     - Copiez-collez exactement cette ligne complète (ne tapez pas manuellement)
   - Si vous voyez une erreur "Invalid Redirect: cannot contain whitespace", vérifiez qu'il n'y a pas d'espaces et que l'URI est complète

3. **Sauvegardez**
   - Cliquez sur **"SAVE"** en bas de la page
   - Attendez 1-2 minutes pour que les changements soient propagés

## Vérification

Après avoir ajouté le redirect URI :
1. ✅ Le code Flutter est déjà configuré avec votre Client ID Web
2. ✅ Nettoyez et reconstruisez l'app :
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```
3. ✅ Testez la connexion Google - l'erreur "Missing required parameter: redirect_uri" devrait disparaître

## Configuration Actuelle

- **Client ID Web** : `641148541518-6d3nk8rgsctrblf90623ilu1l2tr7n3a.apps.googleusercontent.com` ✅ (déjà dans le code)
- **Redirect URIs existants** :
  - `http://127.0.0.1:8000/connect/google/check`
  - `https://9m2.coffee/connect/google/check`
  - `https://www.9m2.coffee/connect/google/check`
- **Redirect URI à ajouter** : `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/` ⚠️

## Note

Le redirect URI iOS utilise le format spécial `{URL_SCHEME}:/` où `{URL_SCHEME}` correspond à l'URL scheme configuré dans votre `Info.plist` iOS.
