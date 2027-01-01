# Trial B: video

A throwaway app played real course videos and showed what we learned about each one. The app is gone, and this page keeps the answers.

[The tag `trials`](https://github.com/WeBuddhist/wb-academy-app/tree/trials) is the last version that has it, with [how to run it](https://github.com/WeBuddhist/wb-academy-app/blob/trials/docs/trials/video.md#try-it).

An iPhone simulator has no small window, but an iPad simulator does. YouTube didn't start in either then, not even in Safari, so only a real iPhone could answer for YouTube. Step 3 found that a simulator does play some videos, such as those of our courses on staging, but often gets stuck when one begins in the middle.

The trial's device test didn't pass on a real iPhone: the app couldn't sign in to the pretend server on the phone, and we don't know why.

## Answers

### Which player

**Flutter's own player, `video_player`, with a small native part of ours for the small window.** This differs from the plan, which was to try a community player first, and to drop the small window if we took the official one. We don't have to drop it: our own part is about 140 lines on Android and 100 on iPhone, and it works on an Android emulator and an iPad simulator. iPhone simulators have no small window, but a real iPhone 16 opens it with the button.

We compared three community players by reading their code and building each one into our app. None was played on a phone.

| | Official, with our part | `better_native_video_player` | `better_player_plus` | `better_player` |
|---|---|---|---|---|
| Small window | Button and automatic, on both | On Android only from full screen | On Android not automatic | Not automatic on either |
| Upkeep | Flutter's own team | In effect one person | In effect one person | In effect one person |
| Added to the Android app | About 0.3 MB | About 1.3 MB | About 3.7 MB | About 3.2 MB |
| Main worry | An update can break our iPhone part | On iPhone the position stops being reported once the lesson closes | A pause can be undone on iPhone | Needs an Xcode setting, or it breaks in store builds |

**For YouTube: a small page of our own around YouTube's official player**, in the web view the lessons already use. It adds no package. The packages for it either break in store builds without an extra setting, are no longer maintained, or draw over YouTube's player, which YouTube forbids.

### Against the pretend server, 25 December 2026

Android 17 emulator, iPhone 17 simulator and iPad Air simulator (iOS 27.3), with `video_player` 2.14.1. The device tests of both trials also pass on a real phone, a Nokia 6.1 Plus with Android 10. There the small window opens by itself too, although Android 8 to 11 do that in another way than newer versions.

| Question | Answer |
|---|---|
| Do MP4 and HLS play? | Yes, on both |
| Does YouTube play? | Yes on Android, with its own full screen. It stops when the learner leaves the lesson or the app. iPhone simulators can't play it, a real iPhone can, see below |
| Do speed and quality work? | Yes, on both, and both are kept when the video opens another way. YouTube only lets learners change its quality in its own menu |
| Does full screen work? | Yes, on both. An iPhone simulator turns sideways again when the learner then leaves the lesson, see the table for real phones |
| Do transcripts follow the video? | Yes, on both. Tapping a line goes to that place |
| Does the small window work? | Yes, on Android and on the iPad simulator, with the button and by itself when the learner leaves the app. The position keeps counting, so a video can reach 80% there. On Android, pausing in the window, closing it and going back to the lesson also work. Those three are not tried on iPad. The device test only covers the button, the rest was tried by hand |
| Does a downloaded video play without internet? | Yes, on both, with the pretend server switched off. Flight mode itself is for real phones |
| Is the position remembered? | Yes, on both, also when the phone stops the app |
| Is 80% noticed once? | Yes, on both, also when the video is opened again, and the server agrees |

**Only together with videos:** the small window needs a setting that lets the app play sound in the background (`UIBackgroundModes`). Apple may ask why an app without videos has it, so it went with the trial.

Known limits, for step 3 of the plan:

- Our iPhone part has to look for the picture inside the official player, which offers no proper way to it. Try the small window again with every update of that package.
- On Android the small window is the whole app, so it can't stay open while the learner uses another screen of the app. The trial closes the window with the lesson on iPhones too. Today's iPhone app keeps it open, so **we have to decide** whether to build that.
- Android shows the app's icon for a moment while the window opens. Telling Android where the picture is should fix that.
- The player's own error messages are not written for learners.
- The trial forgets the sign-in and the list of videos when it closes, so a downloaded video only plays without internet while the trial stays open. Transcripts aren't kept on the phone, though both native apps keep the ones a learner opened.
- On Android the first seconds arrive in the quality Android chooses, also after the learner chose 360p.
- The transcript goes back to the phone's language after full screen.
- The trial's pretend server had answers written by hand. Use answers recorded from staging and cleaned up, as the spec asks.
- Links in YouTube's player, such as "Watch on YouTube", don't open yet. They must open in the browser.
- Full screen always turns the phone sideways, also for a video filmed upright.

From reading the player's code, and not tried:

- If the internet stops halfway, an iPhone waits without saying why.
- On Android a chosen quality is fixed, so 720p can stop and start on a weak connection. "Auto" doesn't have this problem.
- On Android the sound goes on through the speaker when headphones are unplugged. Our own part can fix that.
- On some cheap Android phones the player can fail to start a video ([known problem](https://github.com/flutter/flutter/issues/197860)). Try the oldest phone we can find.

### Against staging, on real phones

Android: a Nokia 6.1 Plus with Android 10, on 25 December 2026. iPhone: an iPhone 16 with iOS 27.3.1, the same day.

Two staging courses are enough to try everything. "Test New Xblock" has YouTube videos, and an HLS video with an English and a Tibetan transcript that we added for this trial. "WeBuddhist Influencer Masterclass - Triratna Edition" has MP4 videos.

| Question | Android | iPhone |
|---|---|---|
| HLS plays | Yes, a public test film whose address was typed in Studio. None of the courses we opened had a video that Open edX itself had turned into HLS | Yes, the same film |
| MP4 plays | Yes | Yes |
| YouTube plays, and in full screen | Yes. It stops when the learner leaves the app | Yes, and its full screen turns with the phone. It stops when the learner leaves the app |
| Transcripts follow the video | Yes, in English and Tibetan, and tapping a line goes to that place | Yes, in English and Tibetan. Tapping a line is not tried |
| The app stays upright after full screen, also after leaving the lesson | Yes, but this phone's auto-rotate was off. Try it once with it on | Yes |
| 0.5x and 2x speed | Yes | Yes |
| 360p on a weak connection | 360p plays on good Wi-Fi. A weak connection is not tried | 360p plays on good Wi-Fi. A weak connection is not tried |
| The small window opens on leaving the app, and its buttons work | Yes. A video paused there is still paused back in the lesson | Yes, also by itself, if the iPhone allows it, see below. Pausing and closing it work |
| A video reaches 80% in the small window, and the server agrees | Yes | Yes |
| A downloaded video plays in flight mode | Yes with Wi-Fi and mobile data off. Flight mode itself is not tried | Yes with the internet switched off. A video that isn't downloaded doesn't play then |
| The position is kept after closing the app | Kept after leaving the lesson. Closing the app is not tried on this phone | Yes |
| What happens when headphones are unplugged | Not tried | Not tried |
| What happens when a call comes in | Not tried | Not tried |
| The screen stays on | Yes, 49 seconds of HLS on a phone that turns off after 30 | Not tried |

This Nokia is the oldest Android phone tried so far.

**An iPhone has its own setting for this**, in Settings, under General, Picture in Picture. With it switched off, the video stops when the learner leaves the app, and only the button in the lesson opens the small window. It was off on the iPhone we tried, so expect questions about it.

Found on the way, for step 3 of the plan:

- **Staging offers an English transcript for videos that have none**, and then answers 404. The server's code adds English to the list without looking for the file. The trial shows "The transcript didn't load (404)", but the real app should treat that answer as "no transcript" and show nothing. On 1 January 2027 we asked for one transcript in each of 40 courses there: 11 came, 28 answered 404 and one 500.
- **YouTube's full screen on an iPhone has a small window button.** The iPhone draws that full screen, not our app. YouTube forbids a small window, so find a way to switch the button off. Step 3 closes the window as soon as it opens, which still has to be seen on a real iPhone.
- **On an iPhone the small window stays open after the learner comes back**, and covers the top of the lesson, with its Back button. Close it then.
- **Loading needs a sign.** While a video loads, the screen is black and the length says 0:00. On the iPhone this took several seconds.
- **Downloads are large.** A video of 3 minutes and 15 seconds was 159 MB. Show the size before the download starts. For videos whose address was typed in Studio the server gives one file, no other qualities, and 0 as its size, so the app has to ask the file's own server.

## What step 3 can bring back

To copy a file or a folder from the tag `trials`, for example:

```bash
git checkout trials -- lib/trial/youtube_player.dart
```

These can help:

- `course_player.dart`, `course_video_player.dart`, `small_window.dart` and `youtube_player.dart` in `lib/trial`
- `SmallWindowPlugin.kt`, its lines in `AppActivity.kt`, and `supportsPictureInPicture` in `AndroidManifest.xml`
- `SmallWindowPlugin` in `ios/Runner/AppDelegate.swift`, and `UIBackgroundModes` in `ios/Runner/Info.plist`
- `video_player` in `pubspec.yaml`
- `integration_test/video_trial_test.dart`, which plays the videos in `test/trial/media` with the phone's real player. They need an entry in `pubspec.yaml`, only for the local version. The test uses `lib/trial/trial_app.dart` and `test/trial/fake_open_edx.dart`
