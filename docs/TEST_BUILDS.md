# Test builds

GitHub builds the staging app and sends it to testers: through TestFlight on iPhone and iPad, and through Google Play internal testing on Android. It is **WB Academy Staging**, so it sits next to the real app and never replaces it.

## Send a test build

1. Do the runs against staging that [the plan](PROJECT_PLAN.md#quality) asks for: sign in, complete a lesson, and play a downloaded video offline.
2. On GitHub, open **Actions**, then **Test build**, then **Run workflow**.
3. Choose what testers get: the app, or one of the trials.
4. Press **Run workflow**. Apple needs some more time after the upload before testers see it.

Each build gets the newest translations. The run's summary says which version, and so does the app, under Licenses, Open edX translations.

With **Send** switched off, GitHub only builds the app, to show that it can. It never keeps a copy: this repository is public, so anyone could download it.

If a run fails, start a new one. A repeated run has the same build number, and the stores refuse a number they have seen.

## Set it up once

**Not done yet.** We do this once there is enough in the app to test.

A person has to do this, because it needs the team's accounts. All secrets go in GitHub, never in a file here, a chat or an email.

### 1. GitHub

In the repository's **Settings**, under **Environments**, open `test-builds`, or create it if it isn't there. Under **Deployment branches and tags**, allow only `main`. The secrets below go in this environment, so no other branch can read them.

### 2. The Android key

Google Play recognises our uploads by this key. It is only for the staging app. Create it, and choose a password when asked:

```bash
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -genkeypair -keystore ~/wb-academy-staging-upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

Give it to GitHub:

```bash
base64 -i ~/wb-academy-staging-upload.jks | gh secret set ANDROID_UPLOAD_KEY --env test-builds --repo WeBuddhist/wb-academy-app
```

And its password, when asked:

```bash
gh secret set ANDROID_UPLOAD_KEY_PASSWORD --env test-builds --repo WeBuddhist/wb-academy-app
```

Then put the file and its password in the team's password manager. After the first upload below, delete the file from your computer.

### 3. Google Play

1. In [Play Console](https://play.google.com/console), create an app called **WB Academy Staging**.
2. Google only accepts the first file by hand. Run `make pull_translations`, then build it on your computer, and type the key's password when asked. If Flutter says it can't strip debug symbols, install **Android SDK Command-line Tools** in Android Studio, under **Settings**, **Languages & Frameworks**, **Android SDK**, **SDK Tools**.

   ```bash
   read -rs "ANDROID_UPLOAD_KEY_PASSWORD?Password: " && export ANDROID_UPLOAD_KEY_PASSWORD && ANDROID_UPLOAD_KEY_FILE=~/wb-academy-staging-upload.jks flutter build appbundle --release --flavor staging --build-number 100
   ```

   Upload `build/app/outputs/bundle/stagingRelease/app-staging-release.aab` under **Internal testing**. This also decides the app's ID, `org.webuddhist.academy.staging`.
3. Finish what Play Console still asks for, until the app is no longer a draft. Add the testers' email addresses.
4. In Google Cloud, switch on the **Google Play Android Developer API**, create a service account, and create a JSON key for it.
5. In Play Console, under **Users and permissions**, invite that service account. Give it only this app, and only the permission to release to testing tracks.
6. Give the JSON file to GitHub, then delete it:

```bash
gh secret set GOOGLE_PLAY_SERVICE_ACCOUNT --env test-builds --repo WeBuddhist/wb-academy-app < ~/Downloads/YOUR_FILE.json
```

### 4. Apple

1. In [Apple Developer](https://developer.apple.com/account/resources/identifiers/list), register the app ID `org.webuddhist.academy.staging`, with **Sign in with Apple** switched on.
2. In [App Store Connect](https://appstoreconnect.apple.com), create an app with that ID, called **WB Academy Staging**.
3. Under **TestFlight**, create an internal group with automatic distribution, and add the testers.
4. Under **Users and Access**, **Integrations**, create a **team key** with the role **Admin**. Apple only signs apps for a key with that role. It can do almost anything in the team's account, so keep it nowhere but GitHub.
5. Give the key to GitHub, then delete the file. Its ID and the issuer ID are on the same page:

```bash
gh secret set APP_STORE_CONNECT_KEY --env test-builds --repo WeBuddhist/wb-academy-app < ~/Downloads/YOUR_KEY.p8
```

```bash
gh secret set APP_STORE_CONNECT_KEY_ID --env test-builds --repo WeBuddhist/wb-academy-app
```

```bash
gh secret set APP_STORE_CONNECT_ISSUER_ID --env test-builds --repo WeBuddhist/wb-academy-app
```

### 5. Firebase, for crash reports

Only if we decide to use crash reports. We decide before the beta.

1. In [Firebase](https://console.firebase.google.com), create a project, with Google Analytics switched off.
2. Add an Android app and an iOS app, both with the ID `org.webuddhist.academy.staging`.
3. Download `google-services.json` and `GoogleService-Info.plist`. These two aren't secret: every copy of the app contains them.

The app doesn't send crash reports yet. Building that needs these two files.
