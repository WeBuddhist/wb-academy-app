# Spec: one WB Academy app for Android and iOS

This says **what** we are building. The [project plan](PROJECT_PLAN.md) says in what order, and the [feature checklist](FEATURE_CHECKLIST.md) is what gets ticked off before launch. If they disagree, this spec wins and the others get corrected.

Words in bold are defined in the [glossary](../GLOSSARY.md). Codes such as (S2) point to checklist rows.

## Problem Statement

WB Academy has two separate mobile apps, one written in Kotlin for Android and one in Swift for iOS. Every feature and fix has to be built, tested and released twice, so the two apps drift apart. Today learners get different things depending on their phone: only iOS has picture-in-picture, only Android has a working update link, and only Android plays a downloaded video from the device while online.

Working on them is also fragile. Settings and translations exist only on people's laptops, and neither app has an automated release.

## Solution

One Flutter app replaces both. It arrives as a normal update to the apps learners already have, does what they can do today, and behaves the same on both platforms.

Learners sign in once after updating, download their videos again, and carry on. The team maintains one codebase, with its settings in the repository, its translations one command away and its releases built automatically.

## User Stories

### Updating from the current app

1. As a learner with the current app, I want the new app to arrive as a normal update, so that I don't have to find and install another one. (G6)
2. As a learner, I want the updated app to open at sign-in without crashing, so that I can get back to my courses. (G6)
3. As a learner, I want files left by the old app deleted for me, so that they don't fill my phone. (G7)
4. As a learner who hasn't updated, I want the old app to keep working, so that I can update when it suits me.

### Signing in

5. As a visitor, I want to search and browse courses before signing in, so that I can decide whether to join. (S1)
6. As a learner, I want to sign in with my email or username and password, so that I can reach my courses. (S2)
7. As a learner, I want to sign in with Google, so that I don't need another password. (S3)
8. As an iPhone or iPad user, I want to sign in with Apple, so that I can keep my email private. (S4)
9. As a visitor, I want to create an account in the app, so that I can start learning. (S5)
10. As a visitor, I want mistakes in the sign-up form explained next to the field, so that I can fix them. (S5)
11. As someone signing in with Google or Apple for the first time, I want to give only the missing details, so that joining is quick. (S6)
12. As a learner, I want a password reset email, so that I can get back in when I forget it. (S7)
13. As someone who joined with Apple on an iPhone, I want to set a password by email, so that I can also use an Android phone. (S7)
14. As a visitor, I want to read the terms and privacy policy, so that I know what I'm agreeing to. (S8)
15. As a learner, I want to stay signed in between visits, so that I don't sign in every time. (S9)
16. As a learner, I want to log out and have my account data cleared, so that I can share or sell my phone safely. (S10)

### Finding and joining courses

17. As a visitor or learner, I want to scroll through the whole catalogue, so that I can see what is on offer. (D1)
18. As a learner, I want to search courses, including invitation-only ones, so that I can find a course I've heard about. (D2)
19. As a learner, I want to filter courses by **Partner** and see how many match, so that I can find courses from an institution I trust. (D3)
20. As a learner, I want to read a course's duration, description, requirements, outcomes and instructors, so that I can tell whether it suits me. (D4)
21. As a learner, I want to watch the intro video, so that I get a feel for the course. (D5)
22. As a learner, I want to enrol in a free, open course with one tap, so that I can start at once. (D6)
23. As a learner, I want to be told why I can't join a course, whether it is invitation-only, not open yet, closed or full, so that I'm not left guessing. (D7)
24. As a learner, I want to read how to get an invitation, so that I know what to do next. (D8)
25. As a learner, I want to buy a paid course in my browser after a clear warning that I'm leaving the app, so that I know where I'm paying. (D9)
26. As a learner who has just paid, I want the course to be open when I return to the app, so that I can start learning. (D9)
27. As a member of staff, I want to hide the Buy button on one platform without an app update, so that I can respond quickly to a store's rules. (D10)

### My courses

28. As a learner, I want my current course first, with a button to start or resume it, so that I can carry on quickly. (L1)
29. As a learner, I want all my courses filtered by **In Progress**, **Completed** or **Ended**, so that I can find an older one. (L2)
30. As a learner, I want to pull down to refresh, so that I see the latest. (L3)
31. As a learner without internet, I want to see my saved courses, so that I can still reach my downloads. (L4)
32. As a learner with no courses yet, I want to be pointed to the catalogue, so that I know how to begin. (L2)

### Inside a course

33. As a learner, I want course home to show my completion, next video, next assignment and grades, so that I know what to do next. (C1)
34. As a learner, I want to browse the course by all content, videos or assignments, so that I can find one kind of thing. (C2)
35. As a learner, I want to hide sections I've completed, so that I can see what's left. (C2)
36. As a learner, I want to be told when a course hasn't started, has ended or no longer lets me in, so that I understand what I can still do. (C3)
37. As a learner, I want to see that a subsection is locked and go to its prerequisite, so that I can unlock it. (C4)
38. As a learner, I want to see my overall progress and grade details, so that I know whether I'm passing. (C5)
39. As a learner, I want to see **Course Dates**, so that I don't miss a deadline. (C6)
40. As a learner who has fallen behind, I want to shift my deadlines when the course allows it, so that I can catch up. (C6)
41. As a learner, I want to see each **Session** with its time, instructor, tools and notes, so that I can attend prepared. (C7)
42. As a learner in another country, I want each **Session** time labelled with the course's time zone, so that I don't mistake it for my own. (C7)
43. As a learner, I want to read handouts and announcements, so that I have everything the course staff shared. (C8)
44. As a learner, I want to view a certificate I've earned, so that I can keep or share it. (C9)

### Lessons

45. As a learner, I want to read text lessons, so that I can study on my phone. (U1)
46. As a learner, I want to switch a Multilingual Text lesson to another language, so that I can study in the one I know best. (U2)
47. As a learner, I want to answer problems and see the result, so that I can check my understanding. (U3)
48. As a learner, I want to complete a written assignment and attach a file, so that I don't need a computer. (U4)
49. As a learner, I want drag-and-drop, survey and library lessons to work, so that I can finish the whole course in the app. (U5)
50. As a learner, I want a rare kind of lesson, such as a word cloud, an external tool or peer instruction, to open in my browser on either platform, so that my phone doesn't decide what I can do. (U6)
51. As a learner, I want a clear message and a browser link when a lesson can't be shown, so that I'm not stuck. (U7)
52. As a learner, I want to move between lessons, see my position and go on to the next section, so that I can study without going back to the outline. (U8)
53. As a learner, I want a lesson marked complete as soon as I finish it, so that I trust my progress. (U9)
54. As a learner, I want only one recording to play at a time, so that sounds don't overlap. (U10)
55. As a learner, I want lessons to be comfortable in dark mode, so that I can study at night. (U11)

### Video

56. As a learner, I want course and YouTube videos to play inside the app, so that I stay in the lesson. (V1)
57. As a learner, I want to read a transcript in a language I choose, so that I can follow the teaching. (V2)
58. As a learner, I want to change speed and quality, so that it suits me and my connection. (V3, the quality of our own videos after launch)
59. As a learner, I want to watch full screen, so that I can see detail. (V4)
60. As a learner, I want a video to continue from where I stopped, so that I don't search for my place. (V5)
61. As a learner, I want a video marked complete once I've watched most of it, so that I don't have to sit through the credits. (V6)
62. As a learner on either platform, I want picture-in-picture for course videos, so that I can take notes while I watch. (V7, after launch)

### Discussions

63. As a learner, I want to browse, filter and sort posts, so that I can find useful conversations. (F1)
64. As a learner, I want to search posts, so that I can see whether my question was already answered. (F2)
65. As a learner, I want to start a discussion or ask a question, so that I can get help. (F3)
66. As a learner, I want to respond and comment, so that I can take part. (F4)
67. As a learner, I want to vote for, follow and report posts, so that good posts stand out and bad ones are dealt with. (F5)
68. As a learner, I want to open another learner's profile, so that I know who I'm talking to. (F6)

### Downloads

69. As a learner, I want to download the videos of a section or a whole course, so that I can study without internet. (O1)
70. As a learner, I want to see, cancel and remove downloads and see the space they use, so that I stay in control of my storage. (O2)
71. As a learner with limited data, I want downloads to wait for Wi-Fi and to choose their quality, so that I don't run up costs. (O3)
72. As a learner without internet, I want to watch my downloaded videos, so that I can study anywhere. (O4)
73. As a learner, I want a downloaded video to play from my phone even when I'm online, so that I don't pay for the data twice. (O4)
74. As a learner who finished a video offline, I want it counted once I'm back online, so that my progress is right. (O4, V6)
75. As a learner without internet, I want to be told which lessons need it, so that I don't think the app is broken. (O5)

### Profile and settings

76. As a learner, I want to view and edit my profile and photo, so that others see me the way I want. (P1)
77. As a learner, I want to choose between a full and a limited profile, so that I control what others see. (P2)
78. As a learner, I want the app in English, Tibetan, Traditional Chinese or Vietnamese, changing at once, so that I can use my own language. (P3)
79. As a learner, I want messages from the server to match the language I chose, so that the app doesn't mix languages. (P3)
80. As a learner, I want a light, dark or system theme that is remembered, so that I set it only once. (P4)
81. As a learner, I want **Course Dates** in my phone's calendar, and to choose which courses, so that I see deadlines beside the rest of my life. (P5)
82. As a learner, I want to turn calendar sync off and have its events removed, so that my calendar stays clean. (P5)
83. As a learner, I want dates shown as "Tomorrow" or in full, so that they read the way I prefer. (P6)
84. As a learner, I want to contact support and open the policy pages, so that I can get help. (P7)
85. As a learner, I want to delete my account, so that I can leave completely. (P8)
86. As a learner who joined with Google or Apple, I want help setting a password first, so that I can delete my account too. (P8)
87. As a learner, I want to be told about a new version with a link that works, so that I can stay up to date. (P9)
88. As a learner, I want to be asked to rate the app only after I've finished a video, so that I'm not interrupted. (P10)

### Everywhere

89. As a tablet user, I want every screen to fit my screen, upright or sideways, so that it isn't just a stretched phone app. (G1)
90. As a Tibetan reader, I want stacked letters shown whole, so that I can read the text. (G2)
91. As a learner who doesn't read English, I want every screen translated where a translation exists, so that I never hit a page I can't use. (G3)
92. As a learner who uses a screen reader or large text, I want every screen to work with them, so that I can study too. (G4)
93. As a learner with a poor connection, I want a clear message and a way to retry, so that I know what happened. (G5)

### The team

94. As a developer, I want settings in the repository and translations one command away, so that I can build the app on any computer.
95. As a developer, I want the staging and live apps side by side on one phone, so that I can test without losing my own app.
96. As a developer, I want every change tested automatically, so that I find out quickly when I break something.
97. As a developer, I want crash reports from the beta on, if we decide to use them, so that I can fix problems testers don't report.
98. As a tester, I want to install the app once there is enough to test, so that my time isn't wasted on empty screens.
99. As the product owner, I want one checklist to sign off, so that I know nothing was lost before we replace the old apps.
100. As a developer, I want to run the app against the backend on my own computer, so that I can work without staging and try backend changes safely.

## Implementation Decisions

### Replacing the current apps

- The app ships as an update to both live listings, as version 3.0.0 on both, with the live app IDs. The iOS ID contains the word "stage" and must stay that way (decision record 0001).
- Nothing is carried over from the native apps' storage. On first opening, the app deletes what they left behind and shows sign-in.
- The app comes in three versions: **local**, **staging** and **production**. Each has its own app ID and name, so all three can be on one phone. Learners only ever get production.
- Supported devices are phones and tablets on Android 7 and iOS 16.4 or newer.

### Shape of the code

- One app, with one folder per feature and a shared core. There are no separate packages.
- Each feature has screens, a Cubit that holds a screen's state, and a repository. Screens never talk to the server or the database directly.
- These parts have a small surface and hide the most detail:
  - **Server client:** sends every request with the right token, language and app identity, renews the token, and turns failures into a few known kinds: offline, signed out, not allowed, not found, update required, other.
  - **Web session:** gives the lesson view a valid web session and renews it when needed.
  - **Lesson view:** given a lesson, shows it and reports what the learner completes in it, and whether their answers are safe, on their way to the server, or would be lost. Nothing else knows how either is detected. The course counts each completion once, however often the page reports it.
  - **Video player:** given a video, plays it from the device or the server, and reports its position and "watched". The player package is hidden behind it.
  - **Downloads:** queues, pauses, resumes and deletes, respects the Wi-Fi setting, and reports the space used.
  - **Unsent work:** keeps completions that couldn't be sent, and sends them when internet returns.

### Signing in

- Each server has its own sign-in application for this app, separate from the native apps', so it can be switched off alone. It is public and uses the password grant. The app never holds a client secret.
- Signing in asks for an asymmetric JWT, sent on every request. Renewing it must ask for one again: the server gives no web session for a symmetric one, so lessons would stop opening. Tokens live in the phone's secure storage.
- When a token expires, all waiting requests share one renewal and are retried once. If the server says the sign-in has ended, the learner is signed out with a message. Any other trouble, such as no internet or a mistake on the server, signs nobody out. One case can't be told apart: a renewal token works once, so if the server's answer gets lost on the way, the learner has to sign in again. If renewal works but the server still answers "not signed in", that means "not allowed" for that one request, and the learner stays signed in.
- Every form is sent with its length. Dart leaves it out unless told, and the server then sees an empty form. Only `invalid_grant` means a wrong password. Any other refusal gets its own message and never blames the password: the server can also refuse the app itself, with a 400 or a 401, or refuse too many attempts.
- Google and Apple tokens are exchanged with the server for our own token. If no account exists yet, sign-up opens with the known details filled in, and asks for no password: the server makes one up. An account with the same email is used if its owner has confirmed that address. Setting it up: [Google and Apple](GOOGLE_AND_APPLE.md).
- The server gives one answer for three cases, and sign-up opens in all of them. Nobody has the Google or Apple account yet: sign-up works. The server can't check it: creating the account fails, and the app says so. Someone here has the same email but never confirmed it: the form says that the email is taken, and they can sign in with their password.
- Apple tells someone's name only the first time they use their account in the app. The app remembers it until it is closed, so they can go back and try again. After that they have to type it. Their email comes every time. The name is written in the order an iPhone uses, as in today's app: the family name first in Chinese letters, and for every name when the app is in Chinese or Vietnamese.
- The app forgets the Google account as soon as it has what the server needs. So logging out leaves nothing of it on the phone, and Google asks again which account to use.
- The sign-up form is drawn from the fields the server describes, not fixed in the app. A field of a kind the app doesn't know is asked as plain text if it is required, and left out if not.
- The server allows 60 new accounts a week from one internet connection, counting refused tries, and only 30 of the checks the native apps make before each try. So the app finds what mistakes it can by itself and then sends the form once. The server's refusal names every mistake, except that it looks for a taken email or username first. If its answer gets lost on the way, the app can't tell that the account was made. The next try then says that the email is taken, and the learner can sign in.
- The server drops the spaces around a new password, but not when someone signs in. The app drops them from the password of a new account before it uses it for either. The sign-in screen sends what was typed, because a password chosen through the email can have such spaces. The server also changes unusual characters of a new password, such as a full-width "！", to ordinary ones, and does the same when someone signs in on the website but not in an app. Such a password works only on the website.
- On an iPhone the app doesn't mark the password of a new account as new. The phone would offer a strong password, and then clear the field before each letter someone types instead. Seen with Flutter 3.50.4 and iOS 27.3, also in a plain Flutter field next to a username.
- If the account is made but signing in fails, the app opens the sign-in screen. Sending the form again would say that the email is taken.
- The server answers a request for a password email the same way whether or not anyone has that address, so the app can't warn about a wrong one. It refuses a second request from the same internet connection within a minute, and a third for the same address within an hour. Refused tries count too, and the refusal doesn't say which limit it was, so the app asks for patience of up to an hour.
- Apple sign-in is offered on iOS only, because Android would need new backend code.
- Deleting an account needs a password. The delete screen offers a "set a password first" email, for people who joined with Google or Apple.

### Inside a course

- A course has seven tabs, as in today's apps: Home, Content, Progress, Dates, Downloads, Discussions and More. The row of tabs moves sideways, and stays at the top while the page scrolls. The bar with the main tabs doesn't show there.
- Home has the button to go on, and below it four cards to swipe: completion, videos, assignments and grades. A card with nothing to show says so. So does the one about grades if the app can't get them, for example because the progress page is switched off for the course on the server.
- The Learn tab says how many assignments are completed. Course home says that too, and how much of the whole course is, by its units.
- The number of completed units is the website's, which also counts units that aren't released yet. If the app can't get it, it counts the units it knows. A unit with nothing to complete counts as complete once the learner has completed something, as on the website.
- The number of completed assignments is the server's, the same on both pages. It includes assignments that are locked, hidden or not released yet, and counts each step of a written assignment that has dates by itself. One with an empty unit isn't completed. If there is nothing else left in it to hand in, it isn't next or late either.
- A card says that the learner is all caught up only when everything it counts is done. What is locked behind something else counts, but is never next.
- The button to go on leads to where the learner completed something last, or else to the first unit that isn't complete and has something in it.
- Content has three lists, as in today's apps: everything, videos and assignments. Each says how much of it is completed. The link on a card of Home opens the list that the card is about.
- Everything is listed by section. A completed section begins closed, and the others begin open. A section that has nothing the learner can see is left out. A subsection leads to a page with its units. One without any never counts as completed, and doesn't keep its section from it. A course that has no units yet still shows its sections, and its cards on Home.
- Videos are listed by section. Assignments are listed by the kind that course staff gave them, with how many of the kind are completed, as on the card about grades, and how much of the grade it counts. Those that staff hid after their day, or whose grade staff keep secret, count too. The kinds have the order of the grades, so this list waits for those the first time. A section or kind that is completed is hidden on these two lists at first. If nothing else is left, the list says so.
- On each list the learner can hide or show what is completed. What they chose, opened or closed stays until they leave the course. So does the card that they swiped to on Home.
- A subsection that is locked says which one to complete first, and leads there. So does a video in it.
- A tab begins at its top, even if the learner had scrolled down on the one before.
- The assignment that is next is the one due first of those that aren't done, even if it is late.
- A course that has ended still opens, and says at the top what the learner can no longer do. No assignment is next then, and none is late.
- A course that can't be opened shows only its picture, name and dates, and why.

### Lessons and completion

- A lesson has a page of its own. The bar has the name of its **Unit**. If the **Unit** has more lessons, the page also says which one this is, such as "2 of 5", and its name.
- "Prev" and "Next" go from lesson to lesson and straight on to the next **Unit**. They leave out empty **Units**, and "Prev" leaves out what is locked.
- The last lesson of a **Subsection** has "Finish" instead of "Next". It says whether the learner has completed the **Subsection**, and leads to the next one or back. If the next one is locked, the app first asks the server whether it still is, and the button turns meanwhile. If it is, or there is no answer, it leads to the page that says what to complete first.
- "Resume" opens the lesson that the learner completed last. On the Learn tab it does the same, with the course below the lesson. "Start Course" only opens the course there. A video in the list of videos has a page of its own, see [Video](#video).
- A completed lesson has a mark at the end of the bar. One with nothing to complete, such as a discussion, has it once the learner has completed something, as with units.
- Text, problems, written assignments, Multilingual Text and similar lessons are shown as the web page Open edX already renders. Only video and discussion are native (decision record 0002).
- The lesson page needs a web session. The app gets one with its token, copies only the session cookie, unchanged, and keeps it until a page shows it no longer works.
- A lost web session usually shows as "page not found", the same as a lesson that isn't there. It can also send the page to sign in, sometimes on another site. Either way the app signs in again and reloads once. If that doesn't help, it shows a message, with a button that opens the lesson in the browser. It says the same on a phone whose web view is too old for the lesson page.
- A web session can also be lost while a lesson is open. The app signs in again without reloading, and the failed request is repeated, so a typed answer isn't lost. The open page keeps its own `csrftoken` cookie: if that changes, the server refuses everything the page sends.
- Completion is detected from the answers to the requests the page itself makes, following the server's own rules (table below). It is credited to the lesson that made the request, not to whichever lesson is on screen, and only once.
- What the learner completes shows at once on every page of the course, whatever the server answers meanwhile. The numbers of completed units and assignments are the server's, so they follow when the learner comes back from the lesson. If something is still locked, the app asks at once, because it may open now. A completion that arrives after the learner left the lesson makes the course, the Learn tab and the page with all courses ask again.
- A lesson's page loads only when the learner opens it. The page counts itself as viewed after a few seconds, even off screen, so loading the next one early would mark it complete unseen. For the same reason, the page sends nothing new once the learner leaves it. What is on its way to the server then still counts: the page stops when the answer is there, or after 20 seconds.
- A Multilingual Text lesson is one lesson. Its translations, which the server lists as children, are not shown as separate lessons.
- A unit that holds only a library is shown as the lessons inside that library. A problem bank, the newer kind, stays one lesson: the server lists all its questions, also those that the learner didn't get. For the same reason, the server never counts a bank as complete if it keeps some questions back, and so the app doesn't either.
- Text, Multilingual Text, problems, written assignments, drag and drop, polls, surveys and libraries open in the app. Hardly any course uses another kind, and those open in the browser.
- What the app can't show yet, or won't, has a page that says so, with a button that opens it in the browser. A discussion is one until step 5. An exam with a time limit always is, as one lesson for the whole **Subsection**.
- A link in a lesson opens in the browser, also one to our own site. Only a link to another place on the same page stays there.
- A lesson is dark if the app is, not only if the phone is. Open edX's pages have no dark colours, so the app turns theirs around, as the native iPhone app does.
- Lessons need internet. Without it, the page says so.
- An answer to a problem, a poll or a survey, marks in a written assignment, feedback on such marks, and a file that isn't uploaded yet are lost if the learner leaves before they submit them. So the app asks first: "Leave without submitting?". "Finish" alone leaves nothing, so the question comes after the window that it opens.
- An answer that is on its way to the server holds the learner up until it has arrived. That is usually too short to notice. After 10 seconds the app asks whether they would rather leave without it.
- The same goes for the text of a written assignment, which the page saves by itself within a few seconds. If the server didn't take it, such as without internet, the app asks.
- If an answer doesn't reach the server, the app says so, because Open edX's pages say nothing. The learner stays on the lesson, with the answer still there, to submit it again.
- The app can't notice an answer that is given by pressing on a picture, or in a small program of the course's own, so it doesn't ask about those.
- By Apple's description, an iPhone may stop a page that nobody sees. The app asks it not to, which iOS 16 doesn't offer. If a page is stopped, the app only hears of what the learner completed just before they left when it next asks for the course.
- The server works out a grade before it opens what the grade unlocks. So the app asks once more after 10 seconds, and "Next section" keeps asking until then. A better second answer can open something too, though the lesson counts as completed only once.
- A learner can add files to a written assignment. An iPhone offers its photos, camera and files, and an Android phone its files.
- "Prev" and "Next" make room for the keyboard while the learner types.
- A recording on a page plays at the first tap, also on an iPhone, and only one plays at a time. The text has the size that the learner chose on their phone.
- Lessons use the official Flutter web view with a small native part of ours, as decided after [Trial A](trials/lessons.md).

| Lesson | The server counts it as complete when |
|---|---|
| Text, Multilingual Text | its top and bottom have both been on screen, and five seconds have passed |
| Problem | an answer is graded, right or wrong. "Closed" or "too soon" doesn't count, though it also answers 200 |
| Written assignment | its final grade is in, which can be days later. Never, if it is worth no points |
| Drag and drop | the first item is dropped or, where there is a Submit button, an attempt is submitted |
| Survey, poll | a vote is accepted |

### Video

- One player on both platforms for our own videos, which are MP4 or HLS files, plus a YouTube player. As decided after [Trial B](trials/video.md), that is Flutter's own `video_player`, and a page of our own around YouTube's player. Both behave the same, unless it says otherwise below.
- A video that is on YouTube and also has a file plays from YouTube, as on the website.
- A downloaded copy always plays before a stream.
- Picture-in-picture comes after launch. It will cover our own videos, not YouTube's. On 1 January 2027 only 27 of the 2,024 videos on staging were files alone, and it needs native code for each platform. Nor can learners choose the quality of our own videos yet, because only HLS has more than one, and no course there used it. There is no Chromecast.
- A video starts by itself when its lesson opens, as in today's apps. When it ends, it stops, and "Next" leads on.
- The transcript is under the video and follows it. Tapping a line goes to that place, or does so as soon as the player is there. It starts in the app's language if the video has it, and otherwise in the first language there is. The app remembers the language that the learner chooses, for the next videos too. The button for that only shows if there is more than one. A video without a transcript shows nothing about it, also if the server promised one and doesn't have it.
- If the learner moves the transcript, it stays there for a few seconds, or until the video goes on. With a screen reader it never moves by itself.
- A video goes on from where the learner stopped. Only the phone remembers that place, not the website. One that was watched to the end begins at its start again, and so does another video that staff put in the same lesson. Logging out deletes the places, like everything else.
- A video counts as watched once the learner is past 80% of it, also if they skipped ahead, as in today's apps. The website does the same at 95%. The app reports it once, and tries again until the server has it, for as long as the course is open. Another video that YouTube suggests doesn't count, and tapping a line of the transcript leads back from it.
- If a video can't play, because it was removed, its owner doesn't allow it in apps or there is no internet, a short message takes its place, with "Try again", which also gets the transcript if that didn't come, and "Open in browser". If the player isn't there after 20 seconds, or the video waited that long, that counts as no internet. If a video from YouTube goes on after all, the message disappears.
- The list of videos keeps its rows. Each begins with a small picture of the video, and a line on it shows how far the learner watched. One of our own has no picture, only the sign to play it. The next video on Home has a picture too.
- A video that was opened from that list or from Home has a row of small pictures above it, and "Prev" and "Next" lead from video to video, leaving out what is locked or in an exam with a time limit. Nor is a video in such an exam the next one on Home. In the list it leads to the page that opens the exam in the browser. The place in the course is below the pictures. A screen that is too low for all this leaves the pictures and the place out. A lesson with a video leaves out which lesson of the **Unit** it is then.
- With the phone held sideways, the video is on the left and the transcript on the right. Full screen has its own button, and turns the screen for a wide video, and back afterwards. An upright one stays upright. An iPhone shows YouTube's by itself.
- On our own videos the app has buttons of its own: play, 10 seconds back and on, where the video is, its speed, and full screen. They go after three seconds while it plays, and come back when the learner touches the video. With a finger on them, a screen reader or a keyboard they stay. The app remembers the speed, for the next videos too.
- While one of our own videos loads or waits for the internet, a sign turns. While it waits, the sign is on the button to pause, which still works. It pauses when headphones come out or a call comes in, and stays paused afterwards. The screen stays on while it plays.
- The buttons on a video from YouTube are YouTube's own, and speed and quality are in its menu, because YouTube allows nothing drawn over its player. Its links, such as "Watch on YouTube", open in the browser.
- The video stops when the learner leaves the lesson or the app, and doesn't begin if they left before it could. So the app closes the small window that an iPhone offers in full screen.

### Data on the device

- One SQLite database, through Drift, holds courses, course structure, dates, progress, downloads, video positions and unsent work.
- The server's answers about courses are kept as they came, each under the address it came from. A screen shows the last answer at once and asks for the newest. If that fails, it says so above what it already shows. An answer the app can't read doesn't replace the one it has. The Learn tab and the page of a course also ask again each time the learner comes back to the app, the page of a course when they come back from a lesson, and the Learn tab and the page with all courses when they come back from a course.
- The page with all courses gets every course and filters them on the phone, so a filter works at once and without internet. It asks for them without progress first, because working that out takes the server longer. Then it asks for the progress, ten courses at a time, and each card shows its own as it comes. Pulling down doesn't wait for that, but begins again.
- The page of a course asks for its contents, for where the learner was, and for their results, all at once. It shows as soon as the first two are here, because the results take the server longer. Without the second, it shows neither, because it couldn't tell whether the learner has begun.
- If the page with all courses has nothing of its own yet, it shows the courses that the Learn tab knows. If some courses are missing, because the server gave only a part or there is no internet, it says how many.
- Pictures of courses are in the phone's cache folder. A picture older than a week still shows at once, while the app asks for it again.
- Logging out deletes the answers, the pictures and all that lesson pages kept, such as the sign-in to the website. So does the next sign-in. An answer or picture that arrives after logging out is thrown away. If the database is damaged, the app does without it until the learner logs out or signs in, which begins a new one.
- The design leaves room for offline text and problem lessons, so adding them needs no restructuring.

### Server contracts

No new backend code is needed for launch. The app uses the standard Open edX APIs, plus:

| Contract | What the app must handle |
|---|---|
| **Partner** list | Public. Contains only **Partners** marked as shown on mobile. Each has a name, a logo and the **Organization** used as the filter value |
| Invite instructions | Public. HTML, or empty. Belongs to the **Partner**, not the course. When it is empty or can't be loaded, the app shows a default message with the support address |
| **Session** list | Only for enrolled learners and staff. Others get the same "not signed in" answer as an expired token, so the app asks only when the learner is enrolled and never signs them out because of it. The list is empty for self-paced courses. Dates and times have no offset and come with the course's time zone. An end time before the start time means the next day |
| Extra course fields | Purchase link, duration, requirements, description, outcomes and instructors. Any can be missing, and some contain HTML |
| Joining a course | The server decides whether a learner can enrol. If that check fails, the Enrol button stays and the server's answer is shown |
| Catalogue | Limited to 20 requests a minute per person, so search waits until typing pauses |
| Buy switch | Values from the LMS admin, sent with the learner's course list. The app remembers the last value, and each build has a default for before sign-in |
| Update prompts | Sent as response headers, or as an "update required" status. The server only recognises the User-Agent format the native apps send, so the app sends the same. This comes with step 6 |
| Image and link addresses | Some are relative and need the server's address added |

- If **Sessions** can't be loaded, **Course Dates** still show.
- The chosen language goes with every request.

### Languages

- English, Tibetan, Traditional Chinese and Vietnamese. English is in this repository. The others start from the iOS translations and live in the team's translations repository (decision record 0003).
- The app starts in the phone's language if it has it, and otherwise in English. A phone in Simplified Chinese gets Traditional Chinese. Once someone chooses a language in the app, the phone's no longer matters.
- A release can't be built without all four languages.
- Missing translations show in English. Nothing is filled in by machine.
- A Tibetan font is bundled. Tibetan month and day names are added, because Flutter has none.
- Dates follow the app's language, not the phone's.
- Labels follow the glossary, so "Schools and Partners" becomes "Partners".

### Look

- The tabs are in a small bar that floats above the page, on both. The page fades out below it, and its end scrolls clear of it.
- Page titles, the way back, buttons, boxes to type in, switches, lists of settings, sheets and alerts look as people know them from their phone: Apple's style on an iPhone, Google's on Android. What they say and do is the same.
- Colours and fonts are the website's, copied by hand from its brand package. Only the values are copied, because the package has a different licence. The website has no dark colours, so the dark ones are ours, made from its browns.
- Cards are the website's too: white, with a fine border, soft corners and a light shadow. They lie on parchment, where the website has white, so that they stand out on a small screen.
- Something late is red and has an icon, because not everyone sees the colour. Each page has at most one saffron button, for what most people come to do.
- DM Sans, the website's font for ordinary text, has no Vietnamese letters, so Vietnamese uses the phone's own font there.
- Light, dark or the same as the phone, which is what it starts with.
- Everything can also be reached with a keyboard, as many iPads have, and a line or another colour shows where it is. What a keyboard or a screen reader moves to stops above the bar with the tabs, not behind it.
- A screen reader says which lesson shows after "Prev" or "Next", and when a lesson becomes completed. An iPhone's is told what to say. Android's finds out by itself, from what is marked as new (`lib/core/announce.dart`).
- The title of each page is a heading, so someone with a screen reader can jump to it. Only Android's licences are without, because that page is Flutter's own.
- The name of a field stands above it, not inside as on the website. Inside, Flutter gives it one line, which cuts off long names in large text.

### Settings, crash reports and releases

- Settings for all three versions are in the repository.
- The local version talks to an Open edX running on the developer's own computer. It works from the Android emulator, an Android phone on a cable, and the iPhone simulator with no address to change. A real iPhone needs a tunnel, whose address goes in a personal file that git ignores.
- Only the local version may use an unencrypted connection. Staging and production refuse one. Signing keys and store credentials are only in GitHub secrets.
- We decide on crash reports before the beta. If we want them, we use Firebase Crashlytics. There is no push and no analytics.
- GitHub checks every change. When someone asks for a test build, it builds the app and sends it to TestFlight and Play internal testing.
- The app is built one stage at a time, and each stage is committed before the next begins.

## Testing Decisions

**What makes a good test here:** it does what a learner does and checks what a learner sees. It doesn't know about Cubits, repositories or tables, so we can rearrange the code without rewriting tests. There are two exceptions. To wait until a page has its answer, however slow the computer is, `test/pages_asking.dart` watches the Cubits. And to see that an update of the app keeps working with the database of an earlier one, a test makes that older database itself.

### The main seam: the whole app against a fake server

Nearly all tests run the real app, through its screens, with only the network replaced. A fake LMS answers requests with recorded, cleaned-up responses from staging. The database is real and temporary. Phone features that can't run in a test (secure storage, web view, video player, calendar, Google and Apple sign-in) have simple stand-ins.

This is one seam, at the highest point we can reach. It covers the server client, repositories, database, Cubits and screens together.

It is also a deliberate change. The native apps' tests replace the layer just below each screen, and none uses a fake server, so a wrong assumption about the server can pass every test.

Every feature is tested here. The cases that matter most:

- An expired token during several requests at once leads to one renewal and no lost request.
- Each reason a course can't be joined shows the right message.
- The Buy switch hides the button on one platform only, before and after sign-in.
- A learner who isn't enrolled opens a course's dates and stays signed in.
- **Sessions** that run past midnight or over several days, or can't be loaded, show correctly beside **Course Dates**.
- Multilingual Text and library units show the right number of lessons.
- A video finished offline is sent once when internet returns.
- Every screen opens in all four languages, in large text, on a phone and a tablet.

### The second seam: real phones against staging

A fake can't prove that a real lesson page or video works. Before each test build, a few full runs on real devices cover:

- signing in;
- completing one lesson of each kind;
- a YouTube video on an iPhone: that it goes on from where the learner stopped, where a simulator often gets stuck, and that its full screen has no small window;
- one of our own videos on a real phone: that it pauses when headphones come out and when a call comes in, that the screen stays on, also on an iPhone, and that an iPhone's turns back after full screen;
- a YouTube video that begins with an advertisement: watching only that must not count as watching the video;
- downloading a video and playing it in flight mode;
- choosing a file for a written assignment, because the phone's own picker covers the app and no test can press in it;
- before launch, installing over the live app.

### Tested on its own

Our scripts in a lesson page and around YouTube's player run inside web pages, so they have their own tests. `make pull_translations` isn't part of the app, so it is tested against a small made-up translations repository. The server client has a small test of its own too: when several requests need a new token at once, they share one renewal. On a screen they only meet by chance.

### Prior art

The Flutter repository has no tests yet. The native apps' tests for enrolment messages, **Session** times, date grouping, library completion and the completion script describe behaviour we are keeping. Their cases carry over, written for the new seam.

## Out of Scope

- Offline text and problem lessons (first after launch)
- Push notifications and analytics
- Live classes, wishlist and learner notes
- Apple sign-in on Android
- Facebook, Microsoft and SAML sign-in
- In-app purchase
- Chromecast
- What's New, Programs, web-based Discover, Branch, Braze, and separate Downloads and Dates tabs
- Web and desktop versions
- New backend code
- New features in the native apps, which get fixes only
- Carrying sign-ins or downloads over from the native apps

## Further Notes

**Licence.** The repository is public, under Apache 2.0, like the native apps. Icons and scripts we reuse from them are under the same licence. Translations that come from Open edX are under CC BY-SA 4.0, which asks us to credit them, which the app does on its licences page, and share our changes to them under the same terms.

**Depended on trials.** Trials [A](trials/lessons.md) and [B](trials/video.md) chose the web view and the video player. What they couldn't answer, such as lessons on real phones, step 3 has to.

**Accepted risk.** Nobody reviews the Tibetan text for now.

**Based on reading, not running.** The description of today's apps comes from their code. Where the checklist turns out to be wrong about today's behaviour, the real behaviour wins.
