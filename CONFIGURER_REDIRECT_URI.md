# Configuration du redirect_uri pour Google Sign-In iOS

## Problème
Erreur Google : "Missing required parameter: redirect_uri" (Error 400: invalid_request)

## Solution

Vous devez ajouter le redirect_uri autorisé dans Google Cloud Console.

### Étapes à suivre :

1. **Allez sur Google Cloud Console**
   - Ouvrez [Google Cloud Console](https://console.cloud.google.com/)
   - Sélectionnez votre projet : `e-learning-1727876602993`

2. **Accédez aux identifiants OAuth 2.0**
   - Dans le menu de gauche, allez dans **APIs & Services** > **Credentials**
   - Trouvez votre Client ID iOS : `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
   - Cliquez dessus pour l'éditer

3. **Ajoutez les redirect URIs autorisés**
   Dans la section **Authorized redirect URIs**, ajoutez ces deux URLs :

   ```
   com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/
   ```

   **Important** : 
   - Notez les deux-points (`:`) à la fin
   - Pas d'espace avant ou après
   - Copiez exactement cette ligne

4. **Sauvegardez**
   - Cliquez sur **Save** en bas de la page
   - Attendez quelques secondes pour que les changements soient propagés

5. **Vérifiez la configuration**
   - Assurez-vous que le **Bundle ID** dans Google Cloud Console correspond à : `coffee.9m2.auth`
   - Vérifiez que le **Client ID** correspond à celui dans votre `Info.plist`

## Format du redirect_uri pour iOS

Pour iOS, le redirect_uri doit être au format :
```
{URL_SCHEME}:/
```

Où `{URL_SCHEME}` est l'un des URL schemes configurés dans votre `Info.plist` :
- `com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`
- `641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t`

## Vérification

Après avoir ajouté le redirect_uri :
1. Attendez 1-2 minutes pour que les changements soient propagés
2. Testez à nouveau la connexion Google dans votre app
3. L'erreur "Missing required parameter: redirect_uri" devrait disparaître

## Note importante

Si vous avez plusieurs Client IDs (un pour iOS, un pour Android, etc.), assurez-vous de modifier le bon Client ID iOS dans Google Cloud Console.
