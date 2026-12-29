# How can the iPhone app look like an iPhone app?

What we decided afterwards is in [ADR 0004](../adr/0004-cupertino-on-iphone-material-on-android.md). This page is what we knew before, so "today" means then.

Researched 29 December 2026, from Flutter's and Apple's own docs, source code and licences. **We ran nothing:** no build, no simulator, no phone. **(measured)** means we calculated it from our own files. **(inferred)** means we concluded it and did not read it anywhere.

Three words to know:

- **Material** is Google's look. The app uses only this today, on both phones.
- **Cupertino** is Flutter's copy of Apple's look, in the package `cupertino_ui`. Flutter draws it. It is not Apple's own code.
- **Liquid Glass** is Apple's look since iOS 26: see-through bars and buttons that float above the page.

## Answer

**Yes, it can be done without building the app twice. Make a small set of our own parts that draw Cupertino on an iPhone and Material on Android (option B). Start with the cheap switches Material already has (option A).** Text, colours, headings and page order stay the same on both.

Four things to know before saying yes:

1. **It will look like an iPhone from before iOS 26.** Flutter's Cupertino parts copy iOS versions up to 18 ([example](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/sheet.dart#L28-L90)). No published version has Liquid Glass ([below](#liquid-glass)).
2. **We will have to change these parts again.** Flutter plans new Liquid Glass parts with new names, and will then remove today's ones ([plan](https://flutter.dev/go/material-ui-cupertino-ui-architecture)). So each Cupertino part should be used in one file of ours only.
3. **App Review doesn't ask for it.** We found no rule that an app must use Apple's parts ([below](#what-apple-asks)). The reason to do it is that learners know these parts, and that the owner wants it.
4. **Today's iPhone app is not very native either.** Its tab bar and sheets are Apple's, but its lists, alerts, buttons and most top bars are drawn by the app itself ([below](#todays-iphone-app)). If people like how it feels, a few parts may be enough.

## Options compared

| | A: Material, with its iPhone switches on | B: our own parts, two looks | C: separate screens | D: Apple's real parts inside Flutter |
|---|---|---|---|---|
| What changes on an iPhone | Log-out question, waiting circle, pull to refresh, tick box | Also the tab bar, large title, settings lists, choice sheets, tap effect | Anything we want | The parts we embed, with real Liquid Glass |
| What still looks like Android | Tab bar, titles, lists, sheets, buttons | Text fields, licences page | Nothing | Everything we don't embed |
| Work now (measured) | About 5 files | About 6 new parts, used in about 10 files, plus the theme and tests | All screens again, for one platform | Swift code for each part, plus B for the rest |
| Work for each new screen | None | Almost none if it uses our parts. A new kind of part costs two looks | Double | As B, plus checks on real iPhones |
| Tests | A few more | The walk through every screen runs once per platform | Two sets | Widget tests can't see inside Apple's parts (inferred) |
| Main risk | The owner still sees an Android app | Work repeated when Liquid Glass arrives | The two apps drift apart | Jerky scrolling, an [open Flutter bug](https://github.com/flutter/flutter/issues/190815) |

## Recommendation

**Option B, in this order:**

1. **Try one page first.** Build Profile and its log-out question in Cupertino, and show it to the owner on an iOS 27 simulator beside today's version. It has a title, a list, a sheet and an alert. If "iOS 18 style" is not good enough for the owner, we learn it here.
2. **Turn on the switches of option A:** the alert, the waiting circle, pull to refresh, the tick box. Turn off Material's ripple on iPhones, but keep a visible pressed state, because [Apple asks for one](https://developer.apple.com/design/human-interface-guidelines/buttons).
3. **Make the shared parts:**

| Our part | iPhone | Android | Where it is used today |
|---|---|---|---|
| Tab bar | `CupertinoTabBar` | `NavigationBar` | [home_screen.dart](../../lib/home/home_screen.dart) |
| Page with a large title | Large title that shrinks into the bar | As now | [tab_page.dart](../../lib/core/parts/tab_page.dart) |
| Page with a back button | `CupertinoNavigationBar` | `AppBar` | [course_screen.dart](../../lib/course/course_screen.dart), [signed_out_page.dart](../../lib/auth/signed_out_page.dart) |
| List with rows | `CupertinoListSection.insetGrouped` | `Card` with `ListTile` | [profile_screen.dart](../../lib/profile/profile_screen.dart), [current_course_card.dart](../../lib/learn/current_course_card.dart) |
| Choose one | Cupertino sheet, tick on the chosen row | As now | [choose.dart](../../lib/core/parts/choose.dart) |
| Ask before doing | `CupertinoAlertDialog` | `AlertDialog` | [profile_screen.dart](../../lib/profile/profile_screen.dart) |

4. **Keep these the same on both:** cards for courses, the saffron button, and text fields. They are our brand, or Cupertino's version does less ([below](#traps-when-mixing)). Our fields already have their name above them, not floating inside as Material does.
5. **Add search, filters and menus when their screens come,** each as one more shared part.
6. **When Liquid Glass parts are published and stable,** change the inside of our parts. The screens stay as they are.

Do this before stage 2 goes on, because each new screen built from plain Material must be changed later (inferred).

If the owner agrees, "One design for both platforms" in [PROJECT_PLAN.md](../PROJECT_PLAN.md) needs new words, for example: "one content, colours and fonts; bars, lists, sheets and alerts follow the phone".

**What would change this:**

- The Liquid Glass parts are published and stable before we start. Then use them directly and skip today's Cupertino.
- The owner wants exactly Apple's look of today. Then try D for the tab bar only, on an older 60 Hz iPhone, with a course page scrolling.
- Reaching the stores soon matters most. Then do A only, and B after launch.
- The owner sees the Profile trial and the difference is too small to matter. Then stop at A.
- iPhone and Android learners need different steps on some screen. Then use C for that screen only.

**Why not C:** almost nothing in our spec differs by platform, so we would pay double for the same content. **Why not D now:** the jerky scrolling bug is open, our lessons already need one embedded native part (the web view), and we would keep Swift code for looks alone.

## Facts

### What already follows the iPhone

These work today with no change ([Flutter's list](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations)):

- Pages slide in from the side, and a swipe from the edge goes back ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/page_transitions_theme.dart#L947-L957)).
- Scrolling bounces at the end. Tapping the status bar goes to the top.
- Selecting text, the text menu, the cursor and the back arrow look like iOS ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/action_buttons.dart#L144-L147)).
- An `AppBar` title is centred if there are fewer than two buttons ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/app_bar.dart#L806-L816)).

These have an `.adaptive` version that we must choose: switch, slider, tick box, radio button, waiting circle ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/progress_indicator.dart#L933)), pull to refresh ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/refresh_indicator.dart#L239)) and alert ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/dialog.dart#L497)). Two details:

- Pull to refresh changes only the spinner, not the movement.
- The alert changes its box, but we must give it Cupertino buttons ourselves. On an iPhone, `showAdaptiveDialog` doesn't close when you tap outside ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/dialog.dart#L1711)).

These have **no** iPhone version in `material_ui` 1.14.0: tab bar, large title, bottom sheet, list row, card, all buttons, text field, search bar, segmented button, licences page, and the ripple when you tap.

### What Cupertino offers

`cupertino_ui` 1.1.8 is already in our `pubspec.lock`, because `material_ui` needs it. To use it we list it ourselves, and add [`cupertino_icons`](https://pub.dev/packages/cupertino_icons), the font for its icons ([code](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/icons.dart#L69-L73)).

| We need | It has | Note |
|---|---|---|
| Tab bar | `CupertinoTabBar` | Full width, like before iOS 26 |
| Large title | `CupertinoSliverNavigationBar` | Also a version with search |
| Settings lists | `CupertinoListSection`, `CupertinoListTile` | Text is cut after one line, see traps |
| Sheet | `showCupertinoSheet` | We set its height with `topGap` ([code](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/sheet.dart#L184-L204)). We found no way to drag between half and full height |
| Choices about an action | `CupertinoActionSheet` | |
| Alert | `CupertinoAlertDialog` | |
| Button | `CupertinoButton`, `.tinted`, `.filled` | |
| Text field | `CupertinoTextField` | No place for an error or help text |
| Search | `CupertinoSearchTextField` | |
| Waiting, pull to refresh | `CupertinoActivityIndicator`, `CupertinoSliverRefreshControl` | |
| Filters side by side | `CupertinoSlidingSegmentedControl` | |
| Pickers | `CupertinoPicker`, `CupertinoDatePicker`, `CupertinoMenuAnchor` | |

### Liquid Glass

- **Not usable yet.** The [request](https://github.com/flutter/flutter/issues/170310) from June 2025 is still open. Nothing in `cupertino_ui` 1.1.8 mentions it.
- **But the work has started.** Flutter's team is taking in the community package `liquid_glass_widgets`. The parts are on a [side branch](https://github.com/flutter/packages/pull/13454). Some inner pieces reached the main branch this month ([blur](https://github.com/flutter/packages/pull/13731), [style setting](https://github.com/flutter/packages/pull/14092)), but apps can't use them.
- On 19 November 2026 Flutter said new features will be ["landing soon"](https://www.youtube.com/shorts/ZXahZAdYfDY), following iOS 27. We found **no date**.
- **What moving will cost.** The [plan](https://flutter.dev/go/material-ui-cupertino-ui-architecture) says the new parts are new classes, and today's `Cupertino...` parts stay in iOS 18 style until they are removed. It expects a new style each year, with the old one removed some months later. So this is work every year, not once.
- Many new names will be the same as Material's, such as `AlertDialog` ([a stated choice](https://github.com/flutter/packages/pull/14092)). Keeping them in our own files avoids confusion.

**If we do nothing on iOS 26 and 27:** Flutter's parts keep their look, because [Flutter draws them itself](https://docs.flutter.dev/resources/faq) and only [Apple's own parts](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass) change by themselves (inferred). The system around them does change, with open bugs:

- The iPhone keyboard is now see-through and can [show what is behind it](https://github.com/flutter/flutter/issues/179482).
- On an iPad, the window buttons can [cover the back button](https://github.com/flutter/flutter/issues/170461).
- The setting that keeps the old look is [ignored](https://developer.apple.com/documentation/bundleresources/information-property-list/uidesignrequirescompatibility) in apps built for iOS 27 or later. We build with Xcode 27.3, so it won't help us (inferred).
- On the folding iPhone, neither package yet [moves its bars](https://github.com/flutter/flutter/issues/198188) the way Apple describes.

### Apple's real parts inside Flutter

- Flutter supports this as [platform views](https://docs.flutter.dev/platform-integration/ios/platform-views). The page warns that they cost speed and that some effects don't work on them. We found no official native tab bar.
- **One on the screen can make scrolling jerky,** even if it doesn't move ([open bug](https://github.com/flutter/flutter/issues/190815), last changed 25 December 2026). One developer measured 3.0 to 3.6% late frames with native glass bars and 1.1% without, on an iPhone 18 Pro ([comment](https://github.com/flutter/flutter/issues/190815#issuecomment-5844170888)). That is one person's measurement, not Flutter's.
- The other way round, an Apple app with Flutter pages inside, is called [add-to-app](https://docs.flutter.dev/add-to-app). Each Flutter page area is then [a separate program](https://docs.flutter.dev/add-to-app) with its own state, so sign-in and courses would have to be shared between them (inferred). That is a new app structure, not a new look.

Packages by others. These are facts, not advice:

| Package | Last release | What it says about itself |
|---|---|---|
| [cupertino_native](https://pub.dev/packages/cupertino_native) | 8 September 2025 | A first try, until Flutter has its own parts |
| [cupertino_native_better](https://pub.dev/packages/cupertino_native_better) | 25 December 2026 | Its parts can show through sheets, so it removes them while a sheet is open |
| [native_glass_navbar](https://pub.dev/packages/native_glass_navbar) | 17 November 2026 | Only the tab bar, Apple's own |
| [adaptive_platform_ui](https://pub.dev/packages/adaptive_platform_ui) | 12 December 2026 | Its native search tab bar is only for demos |
| [liquid_glass_widgets](https://pub.dev/packages/liquid_glass_widgets) | 28 December 2026 | Drawn by Flutter, not Apple's. The source of Flutter's coming parts |

### What Apple asks

From the Human Interface Guidelines (HIG), Apple's design advice:

| Topic | Advice | Our app |
|---|---|---|
| [Tab bar](https://developer.apple.com/design/human-interface-guidelines/tab-bars) | Few tabs, always with a short label, filled icons | Fits. Only the look differs |
| [Top bar](https://developer.apple.com/design/human-interface-guidelines/toolbars) | A large title that shrinks when you scroll | Ours scrolls away |
| [Lists](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables) | Grouped rows, an arrow for "goes deeper", a tick for the chosen one | Close already |
| [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) | One at a time, a handle if it can change size, swipe down to close | Close already |
| [Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts) | Rarely, with short verbs on the buttons | Fits |
| [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons) | At least 44 × 44 points, one or two strong ones per page | Fits. Our tests ask for 48 |
| [Text size](https://developer.apple.com/design/human-interface-guidelines/typography) | 17 points normally, never under 11, and grows with the phone's setting | Ours is 16, 14 and 12, and grows |
| [Own fonts](https://developer.apple.com/design/human-interface-guidelines/branding) | Allowed. Good for headings, with Apple's font for the rest | We use our own for both |
| [Brand colour](https://developer.apple.com/design/human-interface-guidelines/branding) | Little on controls: the main button, the chosen tab | Fits |

- **App Review.** The [review rules](https://developer.apple.com/app-store/review/guidelines/) (16 October 2026) want an app to be more than a website in a wrapper (4.2). We found nothing there that asks for Apple's parts.
- **But the contract does mention design.** The [developer agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/) (29 October 2026), section 3.3.1(G), says apps must follow the HIG. We don't know how strictly Apple applies it. We found no case, and didn't search for one.
- **Apple's font, San Francisco.** Never put its file in the app: the [licence](https://developer.apple.com/fonts/) allows the download only for design drawings. Asking an iPhone for its system font is fine, and Flutter does so by default. Android can't have it.
- **Apple's icons, SF Symbols.** The [Xcode agreement](https://www.apple.com/legal/sla/docs/xcode.pdf), section 2.10 (read in the copy inside Xcode 27.3), allows them only in apps for Apple's products. So they can't go into our Android app. `cupertino_icons` is under the MIT licence and can.
- This is not legal advice.

### Traps when mixing

**Colours and fonts**

- Cupertino parts take our main colour, saffron, for links and the chosen tab. **Saffron on parchment has a contrast of only 2.5 to 1** (measured), and small text needs 4.5. Teal has 8.5. Set `cupertinoOverrideTheme` in [theme.dart](../../lib/core/theme.dart) to use teal, as our Material theme does.
- They **don't** take our fonts or the colour of the bar ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/theme_data.dart#L3095-L3215)). Without the same setting, half the page is in San Francisco.

**Tibetan**

- **The large title will not fit Tibetan as it is.** Cupertino gives that line [52 points](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/nav_bar.dart#L50). At our size 36, a line in our Tibetan font takes 101 (measured from the font file). So we need a set line height, a smaller size, or a large title of our own. Test this first.
- Flutter's Cupertino words **do** exist in Tibetan ([file](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/l10n/cupertino_bo.arb)), and our app already loads them ([code](https://github.com/flutter/packages/blob/material_ui-v1.14.0/packages/material_ui/lib/src/global_material_localizations.dart#L674-L678)). Someone who reads Tibetan should check them. Dates still need our own [tibetan_dates.dart](../../lib/core/tibetan_dates.dart).

**Large text**

- A Cupertino list row cuts its text after one line, with "…" ([code](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/list_tile.dart#L300-L301)). Long course names, Tibetan and large text need more, so our part must set `maxLines` itself. Otherwise our own test for cut text fails.
- The top bar grows its text only up to [1.235 times](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/nav_bar.dart#L78), as Apple's does. The tab bar has a [fixed height of 50](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/bottom_tab_bar.dart#L18-L19), so large labels may not fit (inferred).

**Screen readers**

- Cupertino bars tell VoiceOver "tab 1 of 2" and mark titles as headings. Open reports include the [name of the back button](https://github.com/flutter/packages/issues/13802).
- Flutter 3.50.3 fixed [a serious VoiceOver bug on iOS 27](https://github.com/flutter/flutter/issues/192774). We have 3.50.4. Try VoiceOver by hand on each new part.

**Moving between pages**

- Two Cupertino top bars animate into each other ([code](https://github.com/flutter/packages/blob/cupertino_ui-v1.1.8/packages/cupertino_ui/lib/src/nav_bar.dart#L583-L630)). Our tabs are all on one page at the same time, so each bar needs its own `heroTag`, or the animation turned off. Otherwise Flutter may stop with an error (inferred).

**Text fields**

- Keep Material's `TextField` and only change its look. Cupertino's has no error text, and ours needs special line heights for Tibetan. Flutter's docs say fields should follow the phone, and [do it this way](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations).

**Tests**

- Choose the look with `Theme.of(context).platform`, not `Platform.isIOS`. Only the first can be changed in a test.
- Flutter's `TargetPlatformVariant` runs one test for each platform. Some of our tests already use it.
- [walk_every_screen.dart](../../test/walk_every_screen.dart) looks for Material parts by type, such as `NavigationBar` and `ListTile`, and acts as an iPhone only at its start. It must look for our own parts or the text on screen instead, and run twice. That about doubles the time of that test (inferred).

### What Flutter advises

- Flutter's [guide](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations) separates two things: what the phone does (scrolling, going back), which adapts by itself, and design, which is **our choice**.
- It suggests following the phone for switches, tick boxes, waiting circles, alerts and text fields. It says a tab bar should match the brand, and shows `NavigationBar` on Android with `CupertinoTabBar` on iPhone as another good way.
- It also says that following each phone's habits [builds trust](https://docs.flutter.dev/ui/adaptive-responsive/idioms), but that the default parts are not required, and that more shared styling makes building and testing easier.
- It [advises small shared parts](https://docs.flutter.dev/ui/adaptive-responsive/best-practices), which is how option B works.

### Today's iPhone app

Read at commit `7216188d` (7 December 2026).

| Part | What it uses | Example |
|---|---|---|
| Tab bar | Apple's `TabView`, in our colours | [MainScreenView.swift](https://github.com/WeBuddhist/openedx-app-ios/blob/7216188d080f761e67df45079b6248c24cff7d17/OpenEdX/View/MainScreenView.swift) |
| Top bar | Mostly its own. Apple's is hidden in 26 places. No large titles | [NavigationBar.swift](https://github.com/WeBuddhist/openedx-app-ios/blob/7216188d080f761e67df45079b6248c24cff7d17/Core/Core/View/Base/NavigationBar.swift) |
| Lists | Its own cards. Apple's `List` is not used at all | [SettingsView.swift](https://github.com/WeBuddhist/openedx-app-ios/blob/7216188d080f761e67df45079b6248c24cff7d17/Profile/Profile/Presentation/Settings/SettingsView.swift) |
| Alerts | Its own | [AlertView.swift](https://github.com/WeBuddhist/openedx-app-ios/blob/7216188d080f761e67df45079b6248c24cff7d17/Core/Core/View/Base/AlertView.swift) |
| Sheets | Apple's, in 7 places | [DiscoveryView.swift](https://github.com/WeBuddhist/openedx-app-ios/blob/7216188d080f761e67df45079b6248c24cff7d17/Discovery/Discovery/Presentation/NativeDiscovery/DiscoveryView.swift) |

Pull to refresh, switches and the wheel picker are Apple's too.

## What we could not check

- When Flutter's Liquid Glass parts will be published.
- How any of this looks or feels on an iPhone. The trial in step 1 is for that.
- Whether Tibetan is really cut in Cupertino bars, rows and tabs. The numbers say it is likely.
- Whether the Tibetan words in Flutter's Cupertino parts are good.
- How strictly Apple applies the design sentence in its contract.
- Whether the jerky scrolling would show in our app, on the phones our learners have.
- How well the packages by others work. We read only what they say about themselves.
