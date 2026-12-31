# Working on this app

Read the guide for what you are about to do:

- running the app, its commands, the checks: [docs/LOCAL_SETUP.md](docs/LOCAL_SETUP.md)
- a new feature or screen: [docs/SPEC.md](docs/SPEC.md), and [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md) for how the code is arranged and what comes next
- names, in code and on screen: [GLOSSARY.md](GLOSSARY.md)
- changing an earlier decision: [docs/adr/](docs/adr)

## Rules

- **Production is live, with real learners.** Test on staging or local, on test courses. `--flavor production` replaces the real app on a phone, so use only an emulator or simulator for it.
- **This repository is public.** Passwords, secrets, private addresses and people's names or emails stay out of code, docs and commit messages.
- **During the port, commit each finished step to `main` and push it.** The port ends when this app has replaced the native apps in both stores. From then on, work on a branch and open a pull request.
- **Commits carry only the author's own name,** with no `Co-Authored-By` or other credit to an AI tool.
- **Run `make check` before each push,** and `make device_test` after changing how the app keeps a sign-in, a setting or courses, or how it shows lessons.
- **Stop after each part of a stage.** Say what to try, and wait for an OK before the next one.
- **The native apps and the backend are for reading.** Ask before changing them. The app launches without new backend code.
- **Translations are edited in their own repository,** through a pull request there. Only English is here. A text without a translation stays in English until a person translates it.
- **Build with Cupertino on iPhone and Material on Android.** Screens use the shared parts in `lib/core/parts/`, which choose the look by themselves. A new kind of part gets both looks there ([why](docs/adr/0004-cupertino-on-iphone-material-on-android.md)).
- **Add each new screen to `test/walk_every_screen.dart`.**

## On this kind of Mac

- `flutter` may not be on the PATH. The `make` commands find it by themselves; otherwise it is at `flutter.sdk` in `android/local.properties`.
