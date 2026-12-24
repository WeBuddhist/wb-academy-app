# Lessons stay in a web view

Text, problems, open assessments, drag-and-drop, Multilingual Text and similar lesson blocks are shown as the web page Open edX already renders, inside a web view. Only video and discussion are built natively. Native versions would mean rebuilding every question type, including its grading behaviour, and keeping up with each Open edX release.

## Consequences

- The app needs a web session as well as its own sign-in token, and has to renew that session when it expires.
- Lesson completion is detected by watching the page's own requests, so an Open edX upgrade can break it without any app change.
