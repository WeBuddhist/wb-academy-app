# Trial A: lessons in a web view

A throwaway app opened real lessons and showed what we learned about each one. The app is gone, and this page keeps the answers.

[The tag `trials`](https://github.com/WeBuddhist/wb-academy-app/tree/trials) is the last version that has it, with [how to run it](https://github.com/WeBuddhist/wb-academy-app/blob/trials/docs/trials/lessons.md#try-it).

## Answers

### Against the pretend server, 25 December 2026

Android 17 emulator and iPhone 18 Pro simulator (iOS 27.3), with `webview_flutter` 4.14.1.

| Question | Answer |
|---|---|
| Is Flutter's own web view enough? | Yes, with a small native part of our own on each platform |
| Why the native part? | On Android, Flutter's own way of setting a cookie changes the characters in Open edX's session cookie, so the server can't read it. The native part also adds our script before the page's own |
| Does adding the script early matter? | Yes, for a request the page makes at once. Without it, Android missed 1 of 6 and iPhone missed all 6. With it, neither missed any. Real text lessons wait five seconds, so they are less at risk |
| Why not the community package? | Compared on paper only, not tried. Its last stable version is from 2024 and, from reading its code, doesn't build with our Android tools. Only a test version might. Our native part is about 60 lines on each platform |
| Does the app's sign-in carry into the page? | Yes, on both |
| Is a lost sign-in renewed unnoticed? | Yes, on both, whether it ended on the server, was missing from the phone or was damaged. This holds when opening a lesson, and when submitting an answer in an open one |
| Is a lesson counted once? | Yes, once each time it is opened, also when the page reports a lesson and its translation separately. The app ignores repeats, so only the list of events shows whether a page reported twice |
| Can a learner attach a file? | Yes on Android. Not tried on iPhone |
| Do pop-up questions work? | Yes, on both |
| Do links stay out of the lesson? | Yes, on both. Opening them in the browser is not built yet |
| Do Tibetan and dark mode look right? | Yes, on both. Older Android phones are not tried yet |

Known limits, for step 3 of the plan:

- A written assignment worth no points looks complete to the app, but never is on the server.
- If the sign-in is damaged, not just lost, while a written assignment is open, the page can't load the section it asks for. Trying again should work, because the server also removes the damaged sign-in. We know this from the code and haven't tried it. It should be very rare.
- A graded written assignment reports itself again each time it is opened, so step 3 must not count it again.
- A link to another page of our own site is stopped too. We still have to decide where it should open.

### Against staging, 25 December 2026

iPhone 17 simulator (iOS 27.3) and Android 17 emulator, with a learner account made for testing. It had joined courses with text and problems only.

| Question | Answer |
|---|---|
| Does signing in work? | Yes, on both. The app must send the form's length: Dart leaves it out, and staging then sees an empty form |
| Do text and problems open and look right? | Yes, on both, with Tibetan, pictures and buttons. Sound players show, but were not played. See the blank page below |
| Does each complete once, and does the server agree? | Yes, on both. The events show one report from each lesson. On a course of about 200 lessons, asking the server took 6 seconds |
| Does an answer survive a lost sign-in? | Yes, on both, for all three ways of losing it. The learner sees their result as usual |
| Does a lesson open after a lost sign-in? | Yes, on both. After a damaged sign-in, staging sends the page to its sign-in site, and the app recovers. The trial looks like a browser to the server. If step 3 gives lesson pages our app's identity, the server should answer 401 instead, so test this again |

**A blank page, not explained yet.** On the iPhone simulator, the first lesson after installing stayed blank for over 15 seconds, although the page had arrived. The first time, it still counted as complete. This happened on the first two starts of a new simulator, and not in the nine fresh starts after that. Watch for it on real phones. If it happens there, step 3 must not show or count a lesson before the page is drawn.

### Against staging, on real phones

Not done. Step 3 has to answer these, with the real lesson page. Simulators can't answer for real phones, and the test account had no course with the other kinds of lesson. Use a new learner account for each phone: a finished text lesson doesn't report itself again, so an account that has done the lessons can't test them.

| Lesson | Works | Completes once, and the server agrees | Sign-in lost while it is open |
|---|---|---|---|
| Text | | | not needed |
| Multilingual Text | | | not needed |
| Problem | | | |
| Written assignment with a file | | | |
| Drag and drop, with and without a Submit button | | | |
| Survey or poll | | | |
| Library, any kind inside it | | | not needed |

Also note how Tibetan and dark mode look on real lessons, and the oldest Android phone tried.

## What step 3 can bring back

To copy a file or a folder from the tag, for example:

```bash
git checkout trials -- assets/trial/lesson_page.js
```

- `assets/trial/lesson_page.js`, the script inside a lesson page that notices when it is complete. It needs an entry in `pubspec.yaml`. The trial's entry leaves production out, so don't copy it as it is
- `test/trial/lesson_page_test.mjs`, the script's test. It needs Node and a line in the `Makefile`
- `lib/trial/web_session.dart` and `lesson_screen.dart`, which sign the page in, again if needed. They use `trial.dart`, and `newWebSession()` in `trial_server.dart`, which asks the server for the web session. The app itself has nothing for that yet
- Their native parts: `LessonPagePlugin.kt`, its line in `AppActivity.kt` and `androidx.webkit` in `android/app/build.gradle.kts`, and `LessonPagePlugin` in `ios/Runner/AppDelegate.swift`
- For files in written assignments, `lib/trial/choose_files.dart`, and the camera and microphone texts in `ios/Runner/Info.plist`
- The web view and file packages in `pubspec.yaml`

The trial's pretend server had answers written by hand, and that hid a sign-in bug. Use answers recorded from staging and cleaned up, as the spec asks.
