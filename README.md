<div align="center">

<p>
<a href="https://webuddhistacademy.com">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/banner-dark.webp" />
    <img src=".github/assets/banner-light.webp" width="100%" alt="WB Academy. Buddhist studies, Tibetan language, and global skills made accessible anywhere." />
  </picture>
</a>
</p>

**Find a course, watch its lessons and keep your place, in one app for Android, iPhone and iPad**

[Website](https://webuddhistacademy.com) &nbsp;·&nbsp; [Google Play](https://play.google.com/store/apps/details?id=org.sherab.app) &nbsp;·&nbsp; [App Store](https://apps.apple.com/app/wb-academy/id6747565399) &nbsp;·&nbsp; [Build the app](CONTRIBUTING.md)

</div>

> [!NOTE]
> This app is still being built and isn't in the stores yet. Today you can sign in, open your courses, read and answer their lessons, and watch their videos. Finding and joining courses comes next.

## Demo

The app so far, in four languages, light and dark. See the courses at [webuddhistacademy.com](https://webuddhistacademy.com).

<table align="center">
  <tr>
    <td align="center" width="25%"><img src=".github/assets/welcome-english.webp" width="200" alt="The welcome screen in English" /></td>
    <td align="center" width="25%"><img src=".github/assets/sign-in-tibetan.webp" width="200" alt="The sign-in screen in Tibetan" /></td>
    <td align="center" width="25%"><img src=".github/assets/create-account-vietnamese.webp" width="200" alt="Creating an account in Vietnamese" /></td>
    <td align="center" width="25%"><img src=".github/assets/sign-in-chinese-dark.webp" width="200" alt="The sign-in screen in Traditional Chinese, in dark colours" /></td>
  </tr>
  <tr>
    <td align="center">English</td>
    <td align="center">བོད་སྐད།</td>
    <td align="center">Tiếng Việt</td>
    <td align="center">繁體中文</td>
  </tr>
</table>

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

## Three versions

The icon shows which one you have open. Put the name under it after `--flavor` to run that version.

<table align="center">
  <tr>
    <td align="center" width="33%"><img src=".github/assets/icon-local.png" width="112" alt="The app's icon with a grey ribbon that says LOCAL" /></td>
    <td align="center" width="33%"><img src=".github/assets/icon-staging.png" width="112" alt="The app's icon with a blue ribbon that says STAGING" /></td>
    <td align="center" width="33%"><img src=".github/assets/icon-production.png" width="112" alt="The app's icon, an orange lotus on white" /></td>
  </tr>
  <tr>
    <td align="center"><code>local</code></td>
    <td align="center"><code>staging</code></td>
    <td align="center"><code>production</code></td>
  </tr>
  <tr>
    <td align="center">For building the app, with <a href="docs/LOCAL_SETUP.md#run-local">Open edX on your own computer</a></td>
    <td align="center">For testing, with our test site and its test courses</td>
    <td align="center">For learners, with the live site</td>
  </tr>
</table>

All three fit on one phone. `production` takes the place of the WB Academy app from the store, so run it only on a simulator or an emulator.

## What you can do

This works today:

- **Sign in:** use your email or username, and stay signed in between visits.
- **Continue with Google:** sign in or create an account without a new password. So far, only in the staging version.
- **Create an account:** the app asks for what our site needs, and signs you in.
- **Reset your password:** get an email with a link to choose a new one.
- **See your courses:** the one you were in last comes first, with what is due next. They also show without internet.
- **Open a course:** see how far you are, go on where you stopped, and find every section, video and assignment.
- **Read and answer lessons:** texts, problems, drag and drop, polls, surveys and written assignments, also with a file.
- **Watch videos:** from YouTube or our own, go on where you stopped, and read along in the transcript.
- **Choose a language:** English, Tibetan, Traditional Chinese or Vietnamese. Text that nobody has translated yet shows in English.
- **Choose a theme:** light, dark, or the same as your phone.

Signing in with Apple on an iPhone is built and being set up. Next come finding and joining courses, discussions, certificates and downloads. The [plan](docs/PROJECT_PLAN.md#build-steps) has the order.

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
