<div align="center">

# [WB Academy](https://webuddhistacademy.com)

**Learn Buddhist studies, the Tibetan language and global skills on your phone or tablet**

Find a course, watch its lessons and keep your place, in one app for Android, iPhone and iPad.

</div>

> [!NOTE]
> This app is still being built and isn't in the stores yet. It can sign you in today. Courses and lessons come next.

## Demo

See the courses at [webuddhistacademy.com](https://webuddhistacademy.com). This is the app so far, in English, Tibetan, Vietnamese and Traditional Chinese:

<p align="center">
  <img src=".github/assets/welcome-english.jpg" width="24%" alt="The welcome screen in English" />
  <img src=".github/assets/sign-in-tibetan.jpg" width="24%" alt="The sign-in screen in Tibetan" />
  <img src=".github/assets/languages-vietnamese.jpg" width="24%" alt="Choosing one of the four languages, with Vietnamese chosen" />
  <img src=".github/assets/sign-in-chinese-dark.jpg" width="24%" alt="The sign-in screen in Traditional Chinese, in dark colours" />
</p>

## Install

Get today's WB Academy app from [Google Play](https://play.google.com/store/apps/details?id=org.sherab.app) or the [App Store](https://apps.apple.com/app/wb-academy/id6747565399). When this one is ready, it will arrive as an update.

## Quickstart

To try the unfinished app, install [Flutter 3.50.4](https://docs.flutter.dev/install/archive), exactly that version, with Xcode or Android Studio. Open an iPhone simulator or an Android emulator, then run:

```bash
git clone https://github.com/WeBuddhist/wb-academy-app.git
cd wb-academy-app
flutter run --flavor staging
```

The welcome screen opens in English and says **Server connected**. You are on our test site, so signing in needs an account there.

To build or change the app, start with [CONTRIBUTING.md](CONTRIBUTING.md).

## What you can do

This works today:

- **Sign in:** use your email or username, and stay signed in between visits.
- **Create an account:** the app asks for what our site needs, and signs you in.
- **Reset your password:** get an email with a link to choose a new one.
- **Choose a language:** English, Tibetan, Traditional Chinese or Vietnamese. Text that nobody has translated yet shows in English.
- **Choose a theme:** light, dark, or the same as your phone.

Signing in with Google, or on an iPhone with Apple, is ready in the app and being set up. Next come courses, lessons, video downloads, discussions and certificates. The [plan](docs/PROJECT_PLAN.md#build-steps) has the order.

## Requirements

- **Phones and tablets with Android:** 7 or newer.
- **iPhone and iPad:** iOS or iPadOS 16.4 or newer.

## Notes

- **Only for WeBuddhist Academy:** the app is made for our own [Open edX](https://openedx.org) site. For another one, see Open edX's apps for [Android](https://github.com/openedx/openedx-app-android) and [iOS](https://github.com/openedx/openedx-app-ios).
- **Translations:** they build on the work of the Open edX community, and live in [our translations repository](https://github.com/WeBuddhist/openedx-translations/tree/wba-ulmo1-stage/translations/wb-academy-app).

## License

[Apache 2.0](LICENSE), except:

- **Translations:** based on Open edX's, under [CC BY-SA 4.0](assets/licences/translations.txt). `make pull_translations` brings them.
- **Fonts:** in `assets/fonts/`, under the SIL Open Font License, with each font's text in [assets/licences](assets/licences).
