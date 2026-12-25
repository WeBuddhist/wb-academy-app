# Trial A: lessons in a web view

A throwaway app that opens real lessons and shows what we learn about each one. Only the answers on this page are kept.

## Try it

You need:

- A staging course marked as available on mobile, with the kinds of lesson in the last table on this page. The written assignment must be worth points, and graded by the learner or by staff you can ask.
- **A new learner account for each phone**, joined to that course. A finished text lesson doesn't report itself again, so an account that has done the lessons can't test them.

In Android Studio, choose a phone, choose **lesson-trial** and press Run. Or run:

```bash
flutter run --flavor staging -t lib/trial/main_lessons.dart
```

It takes the place of the staging app on that phone. Run staging again to get it back.

1. Sign in, and open the course. Its lessons are listed by kind, and say when they come from a library.
2. Open one lesson of each kind and finish it. The bar at the bottom says when the app noticed, and whether the server agrees. Tap the bar to see what the page did.
   - Text counts once its top and its bottom have both been on the screen, and five seconds have passed. Scroll to the end.
   - A written assignment counts when it has its final grade. If someone else grades it, open it again afterwards.
3. Test a lost sign-in. Open a problem and type an answer. From the menu at the top right, choose one of the three ways to lose the sign-in, then submit. The answer should go through as if nothing happened. Do this with each way, then try "End the sign-in on the server" on the other kinds that take an answer.
4. Turn on the phone's dark mode, and open a lesson with Tibetan text and one with pictures.
5. Go back to the list, tap **Copy the results**, and send them to the team. They hold lesson titles, but no names or passwords.

To see what happens when our script is added late, the only way Flutter's own web view offers, turn off **Add our script early**. Then do step 2 with another new account. The sign-in still goes through our own native code, because on Android Flutter's own way breaks it.

## Without a server

This runs a small pretend Open edX on your computer, for the local version. It accepts any email with the password `correct horse`.

```bash
dart run test/trial/fake_open_edx.dart
```

```bash
flutter run --flavor local -t lib/trial/main_lessons.dart
```

On Android, run `adb reverse tcp:8000 tcp:8000` first.

The same pretend server tests the trial by itself in a phone's real web view:

```bash
flutter test integration_test/lesson_trial_test.dart --flavor local
```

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

To fill in. Simulators can't answer for real phones, and the test account has no course with the other kinds of lesson.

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

## When the answers are in

Delete the trial, or move what step 3 will reuse. [The video trial](video.md#when-the-answers-are-in) shares most of these files, so delete both together. All of this one is here:

- `lib/trial`, `test/trial`, `integration_test` and `assets/trial`, with its entry in `pubspec.yaml`
- `.run/lesson-trial.run.xml`
- The `node` step in `.github/workflows/checks.yml`, and the same command in `docs/LOCAL_SETUP.md`
- `LessonPagePlugin.kt`, its line in `AppActivity.kt`, and `androidx.webkit` in `android/app/build.gradle.kts`
- `LessonPagePlugin` in `ios/Runner/AppDelegate.swift`
- The camera and microphone texts in `ios/Runner/Info.plist`
- The web view, file and `integration_test` packages in `pubspec.yaml`
- The word `integration_test` in the `dart format` commands, in `.github/workflows/checks.yml` and `docs/LOCAL_SETUP.md`

The pretend server's answers are written by hand, and that hid a sign-in bug. If step 1 or step 3 reuses it, replace them with cleaned-up answers recorded from staging, as the spec asks.
