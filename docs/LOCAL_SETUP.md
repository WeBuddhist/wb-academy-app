# Running the app on your computer

The app comes in three versions. All three can be on one phone.

| Version | Server | Use it for |
|---|---|---|
| **local** | Open edX on your own computer | Everyday work, and trying backend changes |
| **staging** | The staging site | Testing with real course content |
| **production** | The live site | What learners get |

## Set up once

1. Install Flutter **3.50.4** from [flutter.dev](https://docs.flutter.dev/install/archive). The version must match exactly, or the project refuses to build.
2. Install Xcode for iPhone, and Android Studio for Android.
3. In this folder, run:

   ```bash
   flutter pub get
   ```

4. Only for a real iPhone: ask to join the WeBuddhist team on Apple Developer, then add your Apple account in Xcode, under Settings, Accounts. If Xcode reports a signing error, don't change the team or app ID in the project.

## Get the translations

The app runs without this, in English only. To get Tibetan, Traditional Chinese and Vietnamese, or their newest wording:

```bash
make pull_translations
```

It brings them from [our translations repo](https://github.com/WeBuddhist/openedx-translations/tree/wba-ulmo1-stage/translations/wb-academy-app) and lists what still shows in English. If a language is missing or a file has a mistake, it says where and changes nothing. Restart the app afterwards.

- **To correct a translation,** change it in the translations repo, not here. Git ignores the pulled files in this folder, and the next pull replaces them.
- **To add a text to the app,** put the English in `lib/l10n/app_en.arb` here, and add it to `app_en.arb` in the translations repo too, so translators see it.
- **To get the translations of an earlier release,** find their version in that app under Licenses, Open edX translations, and run `make pull_translations REVISION=<version>`.

A release build stops if the translations aren't there.

## Open a phone on your screen

**iPhone simulator**

```bash
xcrun simctl boot "iPhone 18 Pro"
```

```bash
open -a DeviceHub
```

Device Hub shows your simulators on the left and the open one on the right. It replaced the Simulator app in Xcode 27. On an older Xcode, use `open -a Simulator` instead.

For the names of your other simulators, run `xcrun simctl list devices available`.

**Android emulator**

In Android Studio, open Device Manager and start a phone.

**If both are open**

Flutter asks which one to use. To choose it yourself, add its name to any `flutter run` command below:

```bash
flutter run --flavor staging -d "iPhone 18 Pro"
```

## Run from Android Studio

Install Android Studio's **Flutter** plugin, then open this folder, not the `android` folder inside it. At the top, choose a phone, choose `local`, `staging` or `production`, and press Run. This works for Android and iPhone.

What each version needs is below, including a warning about production. If you prefer commands, they are there too.

## Run staging or production

```bash
flutter run --flavor staging
```

No local backend is needed.

Use `--flavor production` for the live one, but **only on a simulator, an emulator or a spare phone**. It has the same ID as the real WB Academy app, so it replaces it. On Android that also erases the real app's sign-in and downloads.

## Run local

You need Docker, and an Open edX already set up with Tutor. If you are starting from nothing, run `tutor dev launch` once, then create an admin with `tutor dev do createuser --staff --superuser NAME EMAIL`. If you don't need a local backend, use staging.

### 1. Start your Open edX

```bash
tutor dev start -d
```

It is ready when <http://local.openedx.io:8000/heartbeat> opens in your browser.

### 2. Start the app

**iPhone simulator**

```bash
flutter run --flavor local
```

**Android emulator, or an Android phone on a cable**

First connect the phone's port 8000 to your computer's. Do this again whenever the phone or emulator restarts.

```bash
adb reverse tcp:8000 tcp:8000
```

```bash
flutter run --flavor local
```

If `adb` isn't found, it is in `~/Library/Android/sdk/platform-tools`.

**A real iPhone**

An iPhone can't reach your computer by that address, so it needs a tunnel such as ngrok to port 8000. Copy `settings/personal.example.json` to `settings/personal.json`, put your full tunnel address in it, including `https://`, and run:

```bash
flutter run --flavor local --dart-define-from-file=settings/personal.json
```

Git ignores `settings/personal.json`, so your address stays on your computer.

The screen should say **Server connected**. If it doesn't, check that the address on the screen is right and starts with `http://` or `https://`, and that the heartbeat page opens in your browser. Then tap **Check again**.

## The sign-in application

Each server needs an entry that lets this app sign people in. On your local Open edX, one command creates it. Replace `YOUR_ADMIN` with your local admin's username:

```bash
tutor dev run lms ./manage.py lms create_dot_application --public --grant-type password --client-id wb-academy-flutter-local "WB Academy Flutter" YOUR_ADMIN
```

Everyone uses the same client ID locally, so nobody has to change a setting.

## Before you commit

These are the same checks GitHub runs. The tests need all four languages, so run `make pull_translations` first if you never have.

```bash
dart format lib test integration_test tool
```

```bash
flutter analyze
```

```bash
flutter test
```

```bash
node --test test/trial/lesson_page_test.mjs
```

The last one tests the script inside lesson pages, and needs [Node](https://nodejs.org).

These tests replace the phone's secure storage with a stand-in. After changing how the app keeps a sign-in, also run this one on an open Android emulator and an iPhone simulator. It needs no server:

```bash
flutter test integration_test/sign_in_test.dart --flavor local
```

After running it on an iPhone simulator, run the next command too. The test leaves its own temporary file set as the app to build, and pressing Run in Xcode then fails with "Command PhaseScriptExecution failed with a nonzero exit code":

```bash
flutter build ios --config-only --debug --simulator --flavor staging
```
