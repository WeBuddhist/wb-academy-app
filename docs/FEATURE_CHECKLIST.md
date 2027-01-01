# Feature checklist

What the Flutter app must do before it replaces the native apps. Launch needs every row ticked on both platforms, except rows marked for one platform only.

- **Today** says which native app has the feature now. It comes from reading the code, not from testing the apps, so correct any row that is wrong.
- **Step** is the build step in the [project plan](PROJECT_PLAN.md#build-steps).
- Words in bold are defined in the [glossary](../GLOSSARY.md).

## Signing in

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| S1 | See a welcome screen, search the catalogue and browse courses before signing in | Both | 1, 4 | ☐ | ☐ |
| S2 | Sign in with email or username and a password | Both | 1 | ☐ | ☐ |
| S3 | Sign in with Google | Both | 1 | ☐ | ☐ |
| S4 | Sign in with Apple | iOS | 1 | n/a | ☐ |
| S5 | Create an account, using the form fields the server asks for | Both | 1 | ☐ | ☐ |
| S6 | Finish creating an account after a first Google or Apple sign-in | Both | 1 | ☐ | ☐ |
| S7 | Ask for a password reset email | Both | 1 | ☐ | ☐ |
| S8 | Open the terms and privacy pages | Both | 1 | ☐ | ☐ |
| S9 | Stay signed in between visits, and be sent to sign-in only when the session has really ended | Both | 1 | ☐ | ☐ |
| S10 | Log out, which clears their account data from the device | Both | 1 | ☐ | ☐ |

## Finding and joining courses

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| D1 | Browse the catalogue, loading more courses while scrolling | Both | 4 | ☐ | ☐ |
| D2 | Search courses, including invitation-only ones | Both | 4 | ☐ | ☐ |
| D3 | Filter courses by **Partner** and see how many match | Both | 4 | ☐ | ☐ |
| D4 | Read a course's duration, overview, description, requirements, outcomes and instructors | Both | 4 | ☐ | ☐ |
| D5 | Play the course intro video | Both | 4 | ☐ | ☐ |
| D6 | Enrol in a free, open course | Both | 4 | ☐ | ☐ |
| D7 | See why a course can't be joined: invitation-only, not open yet, closed or full | Both | 4 | ☐ | ☐ |
| D8 | Read how to get an invitation | Both | 4 | ☐ | ☐ |
| D9 | Buy a paid course in the browser after a confirmation, and see it unlocked on return | Both | 4 | ☐ | ☐ |
| D10 | *(Staff)* hide the Buy button on one platform without an app update | New | 4 | ☐ | ☐ |

## My courses

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| L1 | See their current course first, with a button to start or resume it | Both | 2 | ☐ | ☐ |
| L2 | See all their courses, filtered by **In Progress**, **Completed** or **Ended**, with a lock on those that can't be opened | Both | 2 | ☐ | ☐ |
| L3 | Pull down to refresh | Both | 2 | ☐ | ☐ |
| L4 | See saved courses with no internet | Both | 2 | ☐ | ☐ |

## Inside a course

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| C1 | See course home: completion, next video, next assignment and grades | Both | 2 | ☐ | ☐ |
| C2 | Browse content by All, Videos or Assignments, and hide completed sections | Both | 2 | ☐ | ☐ |
| C3 | See when a course hasn't started, has ended, or no longer lets the learner in (Android today). Our courses have no last day of access of their own, so nothing announces one | Partly | 2 | ☐ | ☐ |
| C4 | See that a subsection is locked, and go to the prerequisite that opens it | Both | 2 | ☐ | ☐ |
| C5 | See overall progress, weighted grade and grade details | Both | 5 | ☐ | ☐ |
| C6 | See **Course Dates**, and shift missed deadlines when the course allows it | Both | 5 | ☐ | ☐ |
| C7 | See **Sessions** on the Dates tab: time, instructor, tools and notes, in the course's time zone | Both | 5 | ☐ | ☐ |
| C8 | Read handouts and announcements | Both | 5 | ☐ | ☐ |
| C9 | View an earned certificate | Both | 5 | ☐ | ☐ |

## Lessons

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| U1 | Read text lessons | Both | 3 | ☐ | ☐ |
| U2 | Read a Multilingual Text lesson and switch its language | Both | 3 | ☐ | ☐ |
| U3 | Answer problems and see the result | Both | 3 | ☐ | ☐ |
| U4 | Complete written assignments, including attaching a file | Both | 3 | ☐ | ☐ |
| U5 | Use drag-and-drop, survey and library lessons | Both | 3 | ☐ | ☐ |
| U6 | Open a rare kind of lesson, such as a word cloud, an external tool (LTI) or peer instruction, in the browser | Partly | 3 | ☐ | ☐ |
| U7 | See a clear message and a browser link for a lesson the app can't show | Both | 3 | ☐ | ☐ |
| U8 | Move between lessons, see their position, and go on to the next section | Both | 3 | ☐ | ☐ |
| U9 | See a lesson marked complete right away, without reloading | Both | 3 | ☐ | ☐ |
| U10 | Play audio inside a lesson, one item at a time | iOS | 3 | ☐ | ☐ |
| U11 | Read lessons comfortably in dark mode | Both | 3 | ☐ | ☐ |

## Video

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| V1 | Play course videos (MP4 and HLS) and YouTube videos | Both | 3 | ☐ | ☐ |
| V2 | Read the transcript and choose its language | Both | 3 | ☐ | ☐ |
| V3 | Change speed. Quality only in YouTube's menu, our own videos get it after launch | Both | 3 | ☐ | ☐ |
| V4 | Watch full screen | Both | 3 | ☐ | ☐ |
| V5 | Carry on from where they stopped | Both | 3 | ☐ | ☐ |
| V6 | Have a video marked complete after watching 80% of it | Both | 3 | ☐ | ☐ |
| V7 | Keep watching in picture-in-picture (our own videos, not YouTube) | iOS | After launch | ☐ | ☐ |

## Discussions

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| F1 | Browse topics and posts, with filters and sorting | Both | 5 | ☐ | ☐ |
| F2 | Search posts | Both | 5 | ☐ | ☐ |
| F3 | Start a discussion or ask a question | Both | 5 | ☐ | ☐ |
| F4 | Respond and comment | Both | 5 | ☐ | ☐ |
| F5 | Vote, follow and report | Both | 5 | ☐ | ☐ |
| F6 | Open another learner's profile | Both | 5 | ☐ | ☐ |

## Downloads

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| O1 | Download videos for a section or a whole course | Both | 6 | ☐ | ☐ |
| O2 | See, cancel and remove downloads, and see the space they use | Both | 6 | ☐ | ☐ |
| O3 | Limit downloads to Wi-Fi, and choose download quality | Both | 6 | ☐ | ☐ |
| O4 | Watch downloaded videos with no internet | Both | 6 | ☐ | ☐ |
| O5 | See a clear message for lessons that need internet | Both | 6 | ☐ | ☐ |

## Profile and settings

| # | A learner can… | Today | Step | Android | iOS |
|---|---|---|---|---|---|
| P1 | View and edit their profile, including the photo | Both | 6 | ☐ | ☐ |
| P2 | Switch between a full and a limited profile | Both | 6 | ☐ | ☐ |
| P3 | Choose English, Tibetan, Traditional Chinese or Vietnamese, effective at once | Both | 1 | ☐ | ☐ |
| P4 | Choose a light, dark or system theme, remembered after a restart | Both | 1 | ☐ | ☐ |
| P5 | Sync **Course Dates** to a calendar, choose which courses, and turn it off | Both | 6 | ☐ | ☐ |
| P6 | Show dates as "Tomorrow" or in full | Both | 6 | ☐ | ☐ |
| P7 | Contact support and open the policy pages | Both | 6 | ☐ | ☐ |
| P8 | Delete their account, including when they joined with Google or Apple | Partly | 6 | ☐ | ☐ |
| P9 | Be told about a new version, with a link that opens the right store page | Android | 6 | ☐ | ☐ |
| P10 | Be asked to rate the app after finishing a video | Both | 6 | ☐ | ☐ |

## Everywhere

| # | The app… | Step | Android | iOS |
|---|---|---|---|---|
| G1 | Works on phones and tablets, upright and sideways | All | ☐ | ☐ |
| G2 | Shows Tibetan text and stacked letters correctly, without clipping | All | ☐ | ☐ |
| G3 | Has no English-only screens where a translation exists | All | ☐ | ☐ |
| G4 | Works with screen readers and large text sizes | All | ☐ | ☐ |
| G5 | Shows a clear message with a retry when there is no internet | All | ☐ | ☐ |
| G6 | Installs over the live app as an update and opens at sign-in without crashing | 1, launch | ☐ | ☐ |
| G7 | Deletes the old app's leftover files, including downloaded videos, the first time it opens after the update | 1, launch | ☐ | ☐ |

## Different on purpose

| Change | Why |
|---|---|
| Everyone signs in again once and re-downloads their videos | Reading both native apps' private storage isn't worth the risk |
| Downloaded videos play from the device even when online | Saves data. iOS streams them today |
| No picture-in-picture at launch, and later on both platforms | Only iOS has it today, for the few videos that aren't on YouTube |
| No choice of quality for our own videos at launch | Only HLS videos have more than one, and no course uses them |
| Chromecast is gone | Only Android had it, and never for HLS or YouTube |
| "Schools and Partners" becomes "Partners" | Matches the glossary |
| Course details can be translated | The iOS headings are fixed in English today |
| The app tells the server which language is chosen | So server text, such as sign-up labels, can match |
| Video completion is sent once | iOS appears to send it twice |
| A finished assignment isn't counted as past due | Both apps count it today, because the server lists it with the others |
| No start date if the course staff gave none | The server then says 2030, and today's apps show that |
| The filter "Expired" is called **Ended** | A course is in it because its end date has passed, and it can usually still be opened |
| A course is only **Completed** with a certificate that the learner can open | The server also counts one that staff hold back or that says they didn't pass |
| The page with all courses has no search button | On Android it searches the catalogue, which belongs to Discover |
| The course card doesn't name the organization | Learners should see the **Partner**, which comes with Discover |

## Not in version 1

- Offline text and problem lessons (first in line after launch)
- Push notifications and analytics
- Live classes, wishlist and learner notes
- Apple sign-in on Android
- What's New, Programs, web-based Discover, Facebook, Microsoft and SAML sign-in, Branch, Braze, and separate Downloads and Dates tabs
