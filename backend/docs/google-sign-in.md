# Google Sign-In

The application uses Google's official account-selection/sign-in UI. It sends
the resulting Google ID token to the backend; the backend verifies the token's
signature, issuer, expiration, audience, and verified email before creating an
application session. The client must not send a claimed email or account ID.

## Google Cloud configuration

1. Configure the OAuth consent screen and add test users while the application
   remains in testing.
2. Create a **Web application** OAuth client. Add every development and
   production web origin to its authorized JavaScript origins.
3. For Android, create an Android OAuth client using the app's package name and
   signing-certificate SHA-1 fingerprints. Include debug and release
   fingerprints as appropriate.
4. For iOS, create an iOS OAuth client using the app's bundle identifier.
   Register its reversed client ID as a URL scheme in `ios/Runner/Info.plist`.

OAuth client IDs are public identifiers, not client secrets. Do not put an
OAuth client secret in the Flutter app.

## Runtime configuration

Configure the backend environment with the client IDs that can be used as ID
token audiences:

```env
GOOGLE_OAUTH_CLIENT_IDS=WEB_CLIENT_ID.apps.googleusercontent.com
```

Provide the same web client ID to Flutter at build/run time. iOS builds also
need the iOS client ID:

```text
--dart-define=GOOGLE_WEB_CLIENT_ID=WEB_CLIENT_ID.apps.googleusercontent.com
--dart-define=GOOGLE_IOS_CLIENT_ID=IOS_CLIENT_ID.apps.googleusercontent.com
```

The iOS ID is only used on iOS; the backend should allow the audiences that the
configured clients actually issue. Keep development and production OAuth
origins and client IDs separate.

## Expected flow

1. The user explicitly presses the Google button. Web uses Google's rendered
   sign-in button; Android and iOS start the native Google account flow.
2. The user chooses an account and completes any consent Google requires.
   Canceling returns to the auth screen without creating an app session.
3. Flutter sends only the Google ID token to `/api/auth/social-login`.
4. The backend verifies the token and creates/links a buyer account using the
   verified Google identity, then returns the application's own session token.
5. Flutter stores that session and routes according to the verified app role.

New Google accounts are created as buyer accounts. Facebook login remains
unavailable until it has its own verified provider-token flow.
