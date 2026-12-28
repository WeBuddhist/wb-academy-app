# Translations live in their own repository

The Tibetan, Traditional Chinese and Vietnamese texts are kept and edited in [WeBuddhist/openedx-translations](https://github.com/WeBuddhist/openedx-translations/tree/wba-ulmo1-stage/translations/wb-academy-app), where the website's translations already are. `make pull_translations` brings them into the app. Git ignores the pulled files here; only English is in this repository.

We considered keeping all four languages here, which our [research](../research/translations.md) preferred: builds then need nothing from elsewhere, and a new text needs one pull request instead of two. We chose the separate repository because translators then have one place for everything, and wording can change without touching the app.

What we accept, and how we deal with it:

- Someone can forget to pull. A release build stops if a language is missing. Everyday builds work without pulling, in English only.
- A pull can bring a mistake. The command checks the files first, and changes nothing if one is wrong.
- The translations change while the app doesn't. Each release says on its licences page which version of the translations it has, and `make pull_translations REVISION=<version>` brings that version back.
