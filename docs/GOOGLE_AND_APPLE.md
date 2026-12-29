# Setting up Google and Apple sign-in

The app shows "Continue with Google" and "Continue with Apple" only in versions that are set up for them. The switches are in `lib/core/settings/app_settings.dart`.

| Version | Google on Android | Google on iPhone | Apple on iPhone |
|---|---|---|---|
| **local** | No | No | No |
| **staging** | Yes, for each signing key that is registered, see below | Yes | Shown. The server must accept the app, see below |
| **production** | Before the beta | Before the beta | Before the beta |

Nothing here is a secret: the IDs ship inside the app. Never add a client secret or a `.p8` key to this repository.

## Google on Android

Google recognises an Android app by its ID and the key it was signed with. In [Google Cloud](https://console.cloud.google.com/auth/clients), in the project for this version of the app:

1. Create a client of the type **Android**.
2. Enter the app ID, such as `org.webuddhist.academy.staging`.
3. Enter the SHA-1 of the signing key. For the app you run from your own computer, this command shows it:

   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
   ```

Every signing key needs its own client: one for each developer's computer, and one for the key Google Play signs with, which is in Play Console under **App integrity**.

Its ID isn't used anywhere. The app gives Google the ID of a client of the type **Web application**, `googleServerId`, which must be in the **same project**. The first number of an ID is its project. It can be the website's own client, or one made for this, without any addresses: our server accepts an account from Google whichever project asked for it.

If a key isn't registered, or the two clients are in different projects, Google's window closes again after someone picks an account, and the app can't tell that from someone closing it.

## Google on iPhone

1. Create a client of the type **iOS**, with the bundle ID of the app.
2. Put its ID in `googleIPhoneId`.
3. In `ios/Runner/Info.plist`, add the same ID backwards as a URL scheme, `com.googleusercontent.apps.…`. Without it, the app crashes when someone taps the button. A test checks that they match.

An app that offers Google must offer Apple too, or Apple rejects it.

## Apple on iPhone

1. In [Apple Developer](https://developer.apple.com/account/resources/identifiers/list), open the app's ID and switch on **Sign in with Apple**.
2. In the LMS admin, under **Provider Configuration (OAuth)**, choose **Update** next to Apple. Add the app's bundle ID to `AUDIENCE` in **Other settings**, and keep what is already there: the website and the current app use it.
3. Set `offersApple` to `true`.

If the server doesn't accept the app, everyone who uses Apple is taken to sign up, even with an account. Creating one then says that their Apple account couldn't be checked.

### Still to try

Nobody has signed in with a real Apple Account yet. Do it in the first TestFlight build, after steps 1 and 2 above. That build also tests its own signing: GitHub adds Apple's permission in a separate step, which hasn't run yet.

- An Apple Account goes straight in if staging has an account with the same, confirmed email.
- Any other opens the sign-up form, with the name and email filled in. After that, signing in again goes straight in.
- **Hide My Email** opens the sign-up form too, because the server sees a different address.
- Closing Apple's window leaves the learner on the sign-in page, with no error.
