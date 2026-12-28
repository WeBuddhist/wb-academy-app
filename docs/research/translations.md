# How should the app get its translations?

Researched 28 December 2026, from source code, official docs and licences. **(tested)** means we ran it. **(inferred)** means we concluded it and did not read it anywhere.

## What we decided

The team chose a version of the plan below, not this report's advice: see [decision record 0003](../adr/0003-translations-live-in-their-own-repository.md). It avoids drawbacks 1, 2, 4 and 5 by using our own command instead of `atlas`: it stops if a language is missing or a file is wrong, and it notes which version it brought. GitHub's checks pull too. Drawbacks 3, 6, 7 and 8 remain. Before the first store release we have to decide whether it uses `wba-ulmo1-stage` or `wba-ulmo1-prod`.

Tested since, with Flutter 3.50.4:

- English alone builds without an error, so the check for missing languages has to be our own (F1).
- With only `app_zh.arb`, phones in every kind of Chinese get it.
- A misspelled `{name}` gives no error until the app is compiled. Our command finds it.
- Flutter starts in the first language in its list if it doesn't have the phone's. In alphabetical order that is Tibetan, so the app keeps its own list with English first.

## Answer

**The plan works, and it is the normal Open edX way. But it is not the best way for this app. Keep the ARB files in this repo and edit them here (option B).**

- The plan solves a problem we don't have: many repos sharing one Transifex project. We have one app, four languages, and no Transifex.
- It adds problems we don't have today: builds that can't be repeated, a pull someone can forget, and two pull requests for each new text.
- It goes against our own [plan](../PROJECT_PLAN.md) and [spec](../SPEC.md), which say translations live in this repo "so that I can build the app on any computer" (story 94).

If the team wants to keep editing in the fork, use option C: pull with a script, **commit the pulled files here**, and review them like code. Don't ship the plan as written.

## Drawbacks of the plan, most serious first

1. **A failed pull can look like a success.** If the folder is missing, `atlas` prints "Translations pulled successfully!" and exits with 0, leaving an empty folder (tested). Flutter then builds only the languages it finds, with no error ([F1](#flutter)). So the "stop if missing" check is the only protection, and we must write it ourselves.
2. **Old releases can't be rebuilt.** The plan pulls a branch, which moves. `atlas` deletes its `.git` folder and doesn't record the commit it used ([A1](#atlas)). The same app commit can give two different apps.
3. **A new text needs two pull requests in two repos,** in the right order. Nothing links them. If the English changes but its key does not, nothing marks the old translations as out of date (inferred; true of every option without a translation tool, but easier to miss across two repos).
4. **Errors show up late, in the app build.** The fork's check covers only `.po` and `.json` files ([source](https://github.com/WeBuddhist/openedx-translations/blob/8d5aaeb1f3c234f56580955d82b9d1da0539bfff/scripts/validate_translation_files.py#L64-L68)). A broken ARB file could be merged there and then stop our release.
5. **Our pull requests would test an English-only app.** [checks.yml](../../.github/workflows/checks.yml) doesn't pull translations. If we add the pull, a change in the fork can break an unrelated pull request here (inferred).
6. **It ties the app to website upgrades.** The fork has a branch for each Open edX release. Verawood is already out ([tags](https://github.com/openedx/openedx-translations/tags)), so our folder must be carried to a new branch and our settings changed, though the app's texts didn't change.
7. **It pulls from the stage branch.** The fork also has `wba-ulmo1-prod`, and the two have diverged ([compare](https://github.com/WeBuddhist/openedx-translations/compare/wba-ulmo1-prod...wba-ulmo1-stage)). The plan doesn't say which one a store release uses.
8. **Anyone who can merge to the fork can change the next release,** with no review here. The risk is wrong or harmful text more than code, but Flutter does turn these files into Dart code (inferred).
9. **Filling it only from upstream `main` drops some of our own Tibetan wording,** 63 Android texts. See [below](#the-first-fill).

What the plan does well: it is documented by Open edX and Tutor, the team knows it, all translations are in one place, and wording fixes don't touch the app repo.

## Options compared

| | A: the plan | B: files here | C1: edit in fork, commit the pulled files here | C2: edit in fork, pin a commit here |
|---|---|---|---|---|
| Repeatable builds | No | Yes | Yes | Yes, while GitHub has the commit |
| Forgotten pull | Broken or English-only build | Can't happen | Old texts, but a working app | Same as A on a new computer |
| New text | 2 pull requests | 1 | 2, plus a sync | 2, plus a new pin |
| Effort for translators | Pull request in the fork | Same, in this repo | Same as A | Same as A |
| Rebuild an old release | No | Yes, from its tag | Yes, from its tag | Yes, with network |
| Review before release | Only in the fork | Here, next to the code | Both places | Fork; here only a changed number |
| Risk from a moving branch | Yes | None | Seen in the diff | None until the pin moves |
| Open edX upgrade | Move folder and settings | Nothing to do | Move folder and settings | Same as C1 |
| Main weakness | See above | Translators need this repo; one more place to look | Someone may edit the copy here | Pin is easy to forget; needs `atlas` |

## Recommendation

**Option B:**

1. Keep `lib/l10n/app_en.arb`, `app_bo.arb`, `app_vi.arb` and the Chinese files here.
2. In `checks.yml`, fail if a language file is missing, a file is broken, or a text is empty. List untranslated texts without failing, because the spec lets them show in English.
3. Fill them once, with a script, and record the source commit.
4. Credit Open edX ([licences](#licences)).
5. If translators need something easier than pull requests, connect Weblate or Transifex to this repo.

**What would change this:**

- Translators who don't code already work in the fork and don't want a second repo. Then choose C1.
- The team connects Transifex or Weblate to the fork. Then choose C1.
- The app must share text files with the website. Today each app in the fork has its own folder.
- The app is given to Open edX. Then upstream rules apply.

## Facts

### Open edX

- [OEP-58](https://github.com/openedx/openedx-proposals/blob/eaded034430e6b9c1784f82a5572a0d887a03026/oeps/architectural-decisions/oep-0058-arch-translations-management.rst) (Accepted) gives two reasons for one central repo. Transifex linked one repo to one project (line 109), and release branches are quick to clone (line 115). The first is out of date: Transifex now says you can [link several repos to one project](https://help.transifex.com/en/articles/6265125-github-installation-and-configuration).
- Downsides it admits: keeping translations with the code "has generally simplified the deployment story" (line 212), and developer tools must change too. It says nothing about operators with their own translations.
- The iOS [ADR 0002](https://github.com/openedx/openedx-app-ios/blob/main/docs/0002-atlas-translations-management.rst) says translations are no longer committed to the app repos, and that developers must run `make pull_translations` before a store release (lines 73-74). It doesn't discuss forgotten pulls or repeatable builds. Our Android fork has no such ADR; its [README](https://github.com/openedx/openedx-app-android/blob/main/README.md) covers the same steps.
- Operators **are** told to fork. Both app READMEs show `ATLAS_OPTIONS` with a fork, and [Tutor](https://docs.tutor.edly.io/developing/custom-translations.html) says to add a folder there for custom apps. So the plan follows official advice, though Tutor's is about building the website.
- Each named release has [its own branch](https://github.com/openedx/openedx-translations#main-and-release-branches). We found no instructions for moving a fork's changes to the next one.
- Our fork is 20 commits ahead of upstream `release/ulmo` and 2,534 behind ([compare](https://github.com/WeBuddhist/openedx-translations/compare/openedx:release/ulmo...wba-ulmo1-stage)).

### atlas

Read at [commit 9ac356d](https://github.com/openedx/openedx-atlas/blob/9ac356dcc6f30589a5e14a9950737d32582a3937/atlas); the script is the same as v1.0.0.

- **A1.** Defaults: `openedx/openedx-translations`, branch `main` (lines 391-392). It removes `.git` after the pull (line 586).
- Pinning works with a branch, tag or commit. Use the full hash; a short one fails with 128 (tested).

| Case (tested) | Exit code | Result |
|---|---|---|
| Folder missing | **0** | "Translations pulled successfully!", empty folder |
| Settings file missing (`--config`) | **0** | Nothing pulled |
| Branch missing | 128 | Leaves `translations_TEMP` behind |
| No network | 128 | Leaves `translations_TEMP` behind |
| Next pull after a failure | 3 | Fails until `translations_TEMP` is deleted |

- If the network drops during the file download, it may also exit with 0, because line 577 doesn't check the result (inferred).
- It is a Bash script that needs Git 2.34 or newer. It installs with pip or npm, and only pulls from GitHub ([issue 20](https://github.com/openedx/openedx-atlas/issues/20)).
- It is maintained: v1.0.0 came out on 10 December 2026. Much of the recent work is dependency updates.

### Flutter

Read in Flutter 3.50.4: [types](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter_tools/lib/src/localizations/gen_l10n_types.dart), [generator](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter_tools/lib/src/localizations/gen_l10n.dart), [guide](https://docs.flutter.dev/ui/internationalization).

- **F1.** The app's languages are the ARB files found. English alone is valid, so missing languages give no error (read in code, not built here).
- ARB is JSON: a key and its text, plus an optional `@key` with a description and placeholders. The language comes from the file name or `@@locale`; if both are there, they must match.
- A missing text uses the English one (generator, line 1033). An **empty** text counts as translated, so learners would see a blank.
- `untranslated-messages-file` writes the missing texts to a JSON file. It replaces the summary on screen and does not fail the build.
- `app_zh_HK.arb` needs a base `app_zh.arb`, or generation stops (types, line 780). Texts missing in `zh_HK` but present in `zh` are not reported (generator, line 1074).
- **Decide who sees the base file.** A phone set to Traditional Chinese (Taiwan) gets `zh`, not `zh_HK` ([matching code](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter/lib/src/widgets/app.dart#L148)). If `app_zh.arb` is empty, that learner sees English. We suggest putting the Traditional texts in `app_zh.arb` and leaving `app_zh_HK.arb` as `{}` (inferred; test it). Simplified readers would then see Traditional.
- **Tibetan is partly supported.** Flutter's own buttons and labels [have Tibetan](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter_localizations/lib/src/l10n/material_bo.arb). Dates and numbers do not: with `intl` 0.20.3, `DateFormat` and `NumberFormat` for `bo` throw `Invalid locale "bo"` (tested). An ARB text with a formatted date or number could therefore crash in Tibetan (inferred).
- The documented fix is to [add date symbols and patterns](https://docs.flutter.dev/ui/internationalization) with `initializeDateFormattingCustom`. Numbers can't be added this way, so they must borrow another language's format.
- **iOS:** add each language in Xcode's Localizations (guide), or in `CFBundleLocalizations`, the list of ["localizations handled manually by your app"](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundlelocalizations).
- **Android:** to show in the phone's per-app language setting (Android 13+), the app needs a [locale config](https://developer.android.com/guide/topics/resources/app-languages). The automatic one reads Android `res` folders, not ARB files, so write `locale_config.xml` by hand (inferred).
- Both lists live in this repo under every option, so a new language always needs a change here.

### Plurals

| Language | CLDR 48, used by `intl` 0.20.3 | CLDR 49 (October 2026) |
|---|---|---|
| Tibetan, Chinese | `other` only | `other` only |
| Vietnamese | `other` only | **`one` (for 0 and 1) and `other`** |

Sources: [CLDR 48](https://github.com/unicode-org/cldr/blob/release-48/common/supplemental/plurals.xml), [CLDR 49](https://github.com/unicode-org/cldr/blob/release-49/common/supplemental/plurals.xml), [intl changes](https://pub.dev/packages/intl/changelog). Always write `other`. If a Vietnamese text has `one`, keep the number as a placeholder, because a later `intl` may use it for 0 too (inferred).

### Translation tools

| | Transifex | Weblate |
|---|---|---|
| ARB | [Yes](https://help.transifex.com/en/articles/9502145-flutter-arb), with plurals | [Yes](https://docs.weblate.org/en/latest/formats/arb.html), with plurals |
| Setting | Type `ARB`. The [GitHub guide](https://help.transifex.com/en/articles/6265125-github-installation-and-configuration) takes `file_format` from that type, so `file_format: ARB` (inferred; no example found) | `ARB file`, `lib/l10n/*.arb`, English as base |
| Free for open source | [Sign-up page](https://app.transifex.com/signup/open-source/) offers unlimited open-source projects. Words don't count with an [OSI-approved licence](https://help.transifex.com/en/articles/6212255-what-happens-when-i-am-on-the-open-source-plan-and-want-a-private-project). Full terms: not found | [Free "Libre" plan](https://weblate.org/en/hosting/): public projects only, 160,000 texts. Approval rules: not found |

Transifex's "to translate" and "reviewed only" downloads leave untranslated texts **empty**, which Flutter would show as blanks. The Open edX setup uses reviewed only. CC BY-SA is not a software licence, so ask Transifex if it counts (inferred).

### Licences

- [openedx-translations](https://github.com/openedx/openedx-translations/blob/main/LICENSE) and our fork: **CC BY-SA 4.0**. Both native apps and this repo: **Apache 2.0**.
- If we share those texts, changed or not, we must credit the source, link the licence and say we changed them (section 3a). Our adapted versions must stay under CC BY-SA or a compatible licence (section 3b).
- This applies to every option, because the store app contains the texts. Git-ignoring them doesn't avoid it (inferred).
- To do: add a notice beside the ARB files saying they are CC BY-SA 4.0 and not Apache 2.0, with the source link and "changed by us", and a credit on the app's licences screen.
- Not legal advice. Section 2(a)(5)(C) forbids technical locks that limit these rights. Whether store copy protection counts is a question for a lawyer; the public files here help.

### The first fill

We counted the native apps' texts in the fork ([8d5aaeb](https://github.com/WeBuddhist/openedx-translations/tree/8d5aaeb1f3c234f56580955d82b9d1da0539bfff/translations)), `release/ulmo` and `main` ([bc8293c](https://github.com/openedx/openedx-translations/tree/bc8293c97bb5cbd4fbf6bd5b90febe5d167cce7c/translations)).

| Upstream `main`, not English | Tibetan | Chinese (HK) | Vietnamese |
|---|---|---|---|
| iOS, of 691 | 673 | 676 | 672 |
| Android, of 446 | 426 | 441 | 441 |

- Upstream `main` is the most complete source, so the plan is right to use it.
- But our fork has **343 Tibetan Android texts** that upstream `release/ulmo` lacks. Of these, **63 are worded differently in `main`**, so let a Tibetan reader choose. Another 82 are not in `main`, but 71 of those have no English text in the fork either, so they look unused (inferred).
- The team has not changed the iOS texts in the fork, so nothing is lost there.
- It isn't a plain copy. iOS and Android write placeholders and plurals differently from ARB, and the iOS translation files are UTF-16.
