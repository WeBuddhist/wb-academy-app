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

A known limit:

- If the sign-in is damaged, not just lost, while a written assignment is open, the page can't load the section it asks for. Trying again should work, because the server also removes the damaged sign-in. We know this from the code and haven't tried it. It should be very rare.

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

### The app itself against staging, 31 December 2026

The finished lesson page of step 3, with a learner account, on the iPhone Air simulator (iOS 27.3) and the Android 17 emulator. Fingers were real touches where it matters: typing, dragging and choosing files.

| Lesson | Works | Completes once, and the server agrees |
|---|---|---|
| Problem with three questions | Yes, on both | Yes, also when partly right |
| Drag and drop | Yes, on both | Yes, at the first item that is dropped |
| Drag and drop with a Submit button | Yes, on both | Yes, at Submit |
| Poll, survey | Yes, on both | Yes |
| Written assignment with a file, marked by staff | Yes, on both, with a photo on the iPhone | Yes, once it has its final grade |
| Written assignment, marked by another learner | Yes. Tried on the iPhone | Yes, once the other learner marked it |
| Written assignment, marked by the learner | Yes, on both. The iPhone on 1 January 2027 | Yes, at once, also if the learner leaves right after the last mark |
| Problem bank that gives two of its three questions | Yes. Answered on Android, only opened on the iPhone | No. The server waits for the third one, which the learner never gets |
| A subsection that opens at a certain score | Yes, on both | A wrong answer leaves it locked, and a better one opens it within some seconds |

Found there, and mended in the app:

- On Android, holding an item for longer before dragging it began the phone's own dragging, and nothing was dropped.
- On Android, the keyboard could hide the field that the learner types into.
- On an iPhone, the button to choose files made the page wider than the screen.
- Without internet, a written assignment couldn't save its text, and leaving it lost that without a question. So did leaving with a file that was chosen but not uploaded.

### On real phones

Not done. Simulators can't answer for real phones. Use a new lesson for each phone: a finished one doesn't report itself again. Still to see: the camera, whether an iPhone lets a page that the learner left hear from the server, a sign-in that is lost while a written assignment or drag and drop is open, and the oldest Android phone that the app supports.
