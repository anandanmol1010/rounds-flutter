# Rounds

A two-screen Flutter visit log for field agents. Enter a shop name, pick an outcome and save. Notes and storefront photos are optional. The phone confirms the save as soon as SQLite commits.

**[Watch the 20-second Android demo](https://raw.githubusercontent.com/anandanmol1010/rounds-flutter/main/docs/rounds.mp4)** · [MP4 file](docs/rounds.mp4)

This time-lapse uses screen captures from a physical Android 13 phone. It shows an offline save, the same pending visit after a cold restart, and sync after Wi-Fi returns. The status bar and camera test are excluded for privacy.

<p>
  <img src="docs/today.png" width="30%" alt="Today with a pending visit and two synced shops">
  <img src="docs/entry.png" width="30%" alt="Log visit with Follow up selected">
  <img src="docs/empty.png" width="30%" alt="Empty log with a storefront illustration">
</p>

These are Flutter widget renders with fictional data. The app starts empty.

## Run

Use Flutter 3.44.0 with Dart 3.12 and a running Android emulator or phone. The iOS target needs macOS and Xcode. From the project root run

```sh
flutter run
```

Pick the mobile target if prompted. No account, API key or server is needed. Use a camera-enabled device for photos.

## Try a dropped connection

1. Turn on airplane mode and turn off Wi-Fi. Pull down on Today to refresh. Look for **Offline**.
2. Log a visit. The new row should say **Pending**. Try adding another.
3. Close the app completely and reopen it while offline. Both visits should still be there.
4. Reconnect. Tap the cloud status or wait up to ten seconds for the next check. Each visit changes to **Synced** after the local stub accepts it.

## How it works

- [Storage and sync](lib/visits.dart) use one SQLite row as both the visit and its queue entry. A UUID, timestamp, optional photo bytes and pending flag are written together. There is no second enqueue step that could be lost during a crash.
- [Today](lib/main.dart) queries the current local calendar day, newest first. The pending count and retry pass include earlier days. The app checks at launch, on resume, after saving, on manual refresh and every ten seconds while active.
- The fake endpoint writes to a separate SQLite inbox on the same phone. A unique ID makes repeated delivery safe if the app stops between acceptance and marking the visit synced. A failed send leaves the row pending and the loop continues. Only one pass runs at a time.
- [The form](lib/entry.dart) waits for the local write before closing. It keeps the input on a storage error. A photo is resized before saving. The list reads photo bytes only when opened.
- [The storefront](lib/street.dart) is drawn in Flutter. DM Sans is bundled under the [OFL](assets/OFL.txt), so the UI needs no downloads.

**Demo limits** — Synced means the local stub has a copy. It does not protect against losing the phone or clearing app data. Android checks for a validated network before the sync pass and again before accepting each visit. On iOS an active interface can include Wi-Fi without internet. Retry resumes when the app reopens. Unsaved drafts can be lost if the OS kills the app during capture.

## Check

```sh
flutter analyze
flutter test
```

[Database tests](test/visits_test.dart) reopen a real SQLite file after failure, check the midnight boundary, retry a photo and simulate a lost acknowledgment. [The widget test](test/screens_test.dart) exercises form validation and the offline save flow. To refresh the previews run `flutter test --dart-define=PREVIEW=true test/screens_test.dart`.

## What I’d change next

Replace the inbox with an authenticated API that accepts the visit UUID as an idempotency key. Use the server response to decide when to mark a visit synced and schedule background retries with backoff. That would let an agent lock the phone after the last stop and still finish uploading.

Built with Codex. The local-first approach follows Flutter’s [offline-first guidance](https://docs.flutter.dev/app-architecture/design-patterns/offline-first).
