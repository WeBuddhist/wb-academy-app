# Project plan

Replace the native Android (Kotlin) and iOS (Swift) apps with one Flutter app that does what learners can do today.

- What we are building: [spec](SPEC.md)
- What to tick off before launch: [feature checklist](FEATURE_CHECKLIST.md)
- What our words mean: [glossary](../GLOSSARY.md)
- Why we made the unusual choices: [decision records](adr/)

## Agreed scope

| Topic | Decision |
|---|---|
| Features | Match today's apps. New features wait until after launch |
| Stores | An update to both live listings, starting at version 3.0.0 on both |
| App IDs | Android `org.sherab.app`, iOS `org.sherab.app.stage` ([why](adr/0001-keep-stage-bundle-id-in-production.md)) |
| Devices | Phones and tablets, Android 7 and iOS 16.4 or newer |
| Design | The same content, colours and fonts on both, from the website. The tabs float above the page. Top bars, buttons, boxes to type in, lists, sheets and alerts look like the phone's own: Cupertino on iPhone, Material on Android ([why](adr/0004-cupertino-on-iphone-material-on-android.md)) |
| Languages | English, Tibetan, Traditional Chinese, Vietnamese |
| Lessons | Web view, with video and discussion native ([why](adr/0002-lessons-stay-in-a-web-view.md)) |
| Offline | Videos at launch. Text and problem lessons after |
| Sign-in | Email and Google on both, Apple on iOS only |
| Paid courses | Bought in the browser, with a remote switch to hide the button |
| Backend | No new backend code for launch. Any exception is its own decision |
| Native apps | Fixes only from now on |

We assume the people who maintain the native apps will build this, that they are new to Flutter, and that there is no fixed date.

## How the app is built

- **One app, one folder per feature:** `auth`, `learn`, `course`, `lesson`, `video`, `discover`, `discussion`, `downloads`, `profile`, plus `home` for the tabs and `core` for what they share. We don't copy the native apps' separate modules.
- **Three layers in each feature:** screens, a Cubit that holds the screen's state, and a repository that talks to the server and the database. A Cubit plays the same part as a ViewModel. One for a page about what the server knows extends `AnswerCubit`, which shows the answer from last time and asks for the newest. Screens never call the server directly, except the server status that only testers see. Pictures come from the `PictureStore`, which keeps them on the phone. When something doesn't work, the repository throws a `Problem`, which knows what to tell the learner, and the screen shows it, usually in a `ProblemText`. Above courses it is a `ProblemCard`, with a button to try again.
- **Storage:** one SQLite database through Drift for courses, the learner's place in each video, downloads and unsent work. Sign-in tokens go in the phone's secure storage. The chosen languages, of the app and of transcripts, the speed of our own videos and the theme go in its ordinary settings. Table design leaves room for offline lessons.
- **Two looks:** `core/parts` has the parts that look different on an iPhone and on Android. Screens use those, and never ask which phone it is to choose a look.
- **Movement:** something moves only to show what happened, such as a press, progress or where a message came from. It uses `core/motion.dart`, which keeps still for someone who asked their phone for less movement. While a page loads, an outline of what comes shows instead of a spinner. A mistake in a form disappears as soon as someone corrects it.
- **Settings:** local, staging and production settings are in this repo. Signing keys and store credentials are only ever in GitHub secrets. Each version has its own app ID, so they can be installed side by side.
- **Languages:** English is in this repo. The other three are in the team's translations repo, next to the website's, and `make pull_translations` brings them ([why](adr/0003-translations-live-in-their-own-repository.md)). They start from the iOS translations, which we use as they are. Text with no translation shows in English; we don't fill gaps by machine. We bundle the website's fonts, one of them Tibetan, and add Tibetan month and day names, because Flutter has none.

## What the app needs from the backend

It all exists today. These are the parts that are easy to get wrong:

| Need | Detail |
|---|---|
| Sign-in application | Each server needs an entry for this app under OAuth applications in the LMS admin, with client type **Public** and grant type **Resource owner password-based**. Its client ID goes in our settings. No client secret is used |
| Custom endpoints | `/api/partners/`, `/api/courses/{id}/invite-instructions/`, `/api/course-schedule/v1/{id}/` |
| Extra course fields | `purchase_link`, `duration`, `course_requirement`, `description`, `learning_outcomes`, `instructors` |
| Web session | Lessons need a web session as well as the app's token. It comes from `/oauth2/login/` and must be renewed when it expires |
| App identity | The server recognises our apps by the User-Agent format the native apps send. A different format silently turns off update prompts |
| Buy switch | Entries in the LMS "Mobile configs" admin table, sent with the learner's course list. The app can only read it after sign-in, so each build also has a default |
| Visible courses | My courses only lists courses marked as available on mobile |

## Trials first

Two throwaway apps answer the riskiest questions before we build screens. The code is deleted and only the answers are kept. [The tag `trials`](https://github.com/WeBuddhist/wb-academy-app/tree/trials) is the last version that has it.

**Trial A: lessons in a web view.** On a real Android phone and a real iPhone, against staging:
- The learner's app sign-in carries into the lesson page, and an expired session renews without them noticing.
- Text, problem, written assignment with a file, drag-and-drop, survey, library and Multilingual Text lessons all work.
- Completion is detected exactly once for each.
- Tibetan text and dark mode look right.

We try the official Flutter web view first. It has no built-in way to add our completion script before the page loads. If that makes completion unreliable, we compare the main community package with a small native addition of our own.

Without the script in time, some completions were missed, so we chose our own addition. The community package was compared on paper only, because its stable version doesn't seem to build with our Android tools.

The answers: [Trial A](trials/lessons.md).

**Trial B: video.** On the same phones:
- MP4, HLS and YouTube play, with transcripts, speed, quality and full screen.
- Picture-in-picture works on both platforms for course videos.
- A downloaded video plays in flight mode.
- The position is remembered, and 80% watched is detected.

We planned to try a community player first, because the official one has no picture-in-picture. We compared three of them by reading their code and building them into our app. Then we tried the official player with a small native part of our own instead, which adds picture-in-picture. It works on a real phone with Android 10 and on a real iPhone. We decided on 25 December 2026 to keep it.

The answers, and the parts that step 3 can bring back: [Trial B](trials/video.md).

## Build steps

We build one step at a time and commit each step before starting the next. Each step ends with an app we can run and try. We send it to testers once there is enough to test. A step is done when its checklist rows work on both platforms.

| Step | What | Why here |
|---|---|---|
| 0a | Empty app that opens on both platforms, local, staging and production versions, a local setup guide, automatic checks | Everything else is built on it |
| 0b | Trial A: lessons in a web view | Finds the biggest problem first |
| 0c | Trial B: video, and a button on GitHub that makes test builds | Finds the next biggest |
| 1 | Sign-in, languages, theme | Everything else needs it |
| 2 | Learn tab and course home, in four parts: the current course, all courses with filters, course home, and what is in a course | The way into lessons |
| 3 | Lessons and video, in four parts: texts, lessons to answer, YouTube, and our own videos | The heart of the app, and the riskiest part |
| 4 | Discover, enrol, Buy, invite-only. Also on the Learn tab: a button to the catalogue for a learner without courses, and the **Partner** of each course | |
| 5 | Dates, progress, certificates, discussions | |
| 6 | Downloads, profile, calendar, settings, prompts | |
| 7 | Beta, sign-off and launch | Before the beta, the links in the sentence about the terms must open. Sign-up shows that sentence, once the server sends it, without its links |

## Quality

- **On every change:** formatting, code analysis and tests of the app's logic. `make check` runs them before each push, and GitHub runs them again after it with the Android and iOS builds. During the port we push straight to `main`. After the launch, new features go through a branch and a pull request. If one fails on GitHub, fixing it comes before any new work.
- **Against staging, before each test build:** a few full runs covering sign-in, completing a lesson, and downloading then playing a video offline.
- **On real devices, at the end of each step:** the checklist rows, in English and Tibetan, on a phone and a tablet.
- **Crash reports:** we decide before the beta whether to use Firebase Crashlytics.

## Releases

GitHub builds the app and sends it to TestFlight and Play internal testing. No release depends on one person's laptop. How to send one, and how to set it up: [Test builds](TEST_BUILDS.md).

## Launch

1. Every checklist row is ticked on both platforms.
2. A two-week beta ends with no open crash or data-loss problem.
3. The product owner signs off.
4. Android goes to 20% of users, then everyone. iOS uses Apple's phased release.

A store can pause a rollout, but it can't put the old app back on someone's phone. Until the rollout is complete, we keep the native apps ready to release as an emergency fix under a higher version number. The native repos are archived three months after launch.

## Risks

| Risk | What we do |
|---|---|
| Lesson completion is unreliable in the web view | Trial A, before anything else |
| An Open edX upgrade changes the lesson page | The staging runs check completion before each release |
| A store rejects the browser purchase | Hide Buy on that platform with the switch, then review the store's current rules |
| The team is new to Flutter | Familiar structure, few packages, small steps |
| Nobody checks the Tibetan text | Accepted for now. Learners can report mistakes through support |
| Store privacy forms are out of date | Review both before the beta. They must cover account details and, if we use them, crash reports |

## Things only a person can do

| Task | Needed by |
|---|---|
| Install Flutter on each developer's computer | Step 0a |
| Create the sign-in application on staging, and share its client ID | Step 0b |
| Decide on crash reports and, if we want them, create a Firebase project | Beta |
| Register the staging app with Google ([how](GOOGLE_AND_APPLE.md)). Done, and tried with a real account on both platforms | Step 1 |
| Switch on Apple sign-in for the staging app, let the server accept it, and [try it with a real Apple Account](GOOGLE_AND_APPLE.md#still-to-try) | First TestFlight build |
| Register the live app with Google and Apple in the same way | Beta |
| Write the terms of use. Their page is blank on the test site and on the live one, so sign-up links only to the privacy policy and doesn't ask people to agree to anything. Once `honor_code` is set to `required` in the server's `REGISTRATION_EXTRA_FIELDS`, the app shows the server's own sentence | Beta |
| Decide whether 60 new accounts a week from one internet connection is enough, for example when a whole class joins at school. It is a setting on the server, `REGISTRATION_RATELIMIT` | Beta |
| Add signing keys and store credentials to GitHub secrets, and keep a safe backup of the Android key | First test build |
| Add the Buy switch entries in the LMS admin | Step 4 |
| Create the sign-in application on production | Beta |
| Review the store privacy forms | Beta |
| Run the checklist and sign off | Launch |

## After launch, in order

1. Offline text and problem lessons. Production first needs the offline setting that is already on the backend's staging branch.
2. Push notifications and analytics.
3. Picture-in-picture and a choice of quality for our own videos. The parts that [Trial B](trials/video.md#what-step-3-can-bring-back) tried can come back for it.
4. New features such as live classes, wishlist and notes. Also one place in a video for the app and the website, which needs no new backend code: a video's `student_view_user_state` gives the website's place, as we tried on staging. From reading the code, `save_user_state` changes it.
