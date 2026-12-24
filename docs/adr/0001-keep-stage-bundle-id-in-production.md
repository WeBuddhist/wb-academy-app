# Keep `org.sherab.app.stage` as the production iOS app ID

The live App Store app was published with the bundle ID `org.sherab.app.stage`, and Apple does not allow a published app's bundle ID to change. We are shipping the Flutter app as an update to the existing listings, so production iOS uses `org.sherab.app.stage` and production Android uses `org.sherab.app`. The word "stage" here does not mean the staging environment.

## Considered Options

- **New listing with a clean ID**: rejected because existing users would have to find and install a second app, and the current reviews and installs would be lost.

## Consequences

- The staging build needs a different ID that cannot be mistaken for this one.
