# Rounds

A two-screen Flutter app for logging shop visits when mobile coverage is patchy. A successful save means the visit is on the phone. **Pending** and **Synced** tell the agent whether the local demo endpoint has accepted it.

[![Download Rounds v1.0.0 for Android](docs/download.svg)](https://github.com/anandanmol1010/rounds-flutter/releases/download/v1.0.0/Rounds-v1.0.0.apk)

[Release notes](https://github.com/anandanmol1010/rounds-flutter/releases/tag/v1.0.0) · [Watch the Android walkthrough](#android-demo) · [Download the 20-second MP4](https://github.com/anandanmol1010/rounds-flutter/releases/download/v1.0.0/Rounds-Demo.mp4) · [Run locally](#run)

On Android, download and open the APK, then follow the installer prompts. The release has its own local storage, so visits from a development build won't appear in it.

<p>
  <img src="docs/today.png" width="30%" alt="Today with one pending visit and two synced shops">
  <img src="docs/entry.png" width="30%" alt="Log visit with Follow up selected">
  <img src="docs/empty.png" width="30%" alt="Empty log with a storefront illustration">
</p>

The previews use fictional data. The app starts empty.

## Run

Use Flutter 3.44.0 with Dart 3.12 and a connected Android phone or running emulator. From the project root, run

```sh
flutter run
```

Choose the mobile device if prompted. No account, keys or backend setup required. For photos, use a camera-enabled device. The iOS target requires macOS and Xcode and hasn't been tested.

For a signed Android release, set `ROUNDS_KEYSTORE` to your keystore path and `ROUNDS_STORE_PASSWORD` to the password shared by the store and the `rounds` key. Run `flutter build apk --release`. The signing key is kept outside this repository.

## Android demo

On a physical Android 13 phone, I switched off Wi-Fi with mobile data already off, logged a visit, force-stopped Rounds and reopened it offline. The same visit was still pending. After Wi-Fi returned, it synced. I also saved a photo and checked that the attachment was still listed after a second restart.

<details>
<summary>Play the 20-second phone walkthrough here</summary>

<img src="docs/demo.gif" width="300" alt="Offline save, cold restart with the visit still pending, then sync after Wi-Fi returns">

</details>

[Open the animated walkthrough directly](docs/demo.gif) · [MP4](docs/rounds.mp4)

The time-lapse uses phone screen captures. It omits the status bar and camera test for privacy.

## Try it

1. Turn off Wi-Fi and mobile data. Pull down on Today and check for **Offline**.
2. Tap **Log visit**, enter a shop and choose an outcome. Add a note or photo if you like. Save and check for **Pending**.
3. Close the app completely and reopen it offline. Check that the visit is still there.
4. Reconnect and tap the cloud status, or leave the app open for the next ten-second retry. Look for **Synced** on the same row.

## How it works

- [The form](lib/entry.dart) waits for SQLite to commit before closing. A failed write keeps the form intact. Photo bytes are saved with the visit so the app doesn't depend on a temporary camera file.
- [Storage and sync](lib/visits.dart) use the visit row as the queue entry. Its UUID, timestamp, contents and pending flag are written together. There is no separate enqueue step to lose during a crash.
- [Today](lib/main.dart) shows the current local calendar day, newest first. The pending count and retries include earlier days. Sync runs on launch, resume, save, manual refresh and a ten-second timer while active.
- The fake endpoint writes to a second SQLite table on the phone. A unique visit ID makes redelivery safe after a lost acknowledgment. A rejected visit stays pending while others proceed. Losing connectivity stops the batch until the next retry.

**Limits.** The local inbox cannot recover data after device loss or app removal. Android checks for a validated network before and during sync. The iOS check uses an active network interface, which may lack internet access. Unsaved drafts can be lost if the OS kills the app during camera capture.

## Checks

```sh
flutter analyze
flutter test
```

[SQLite tests](test/visits_test.dart) cover persistence across restart and midnight, photo bytes, connection loss, overlapping retries and duplicate delivery. [Widget tests](test/screens_test.dart) cover form validation, a failed local write, offline saves and automatic retry.

## What I’d change next

Replace the local inbox with an authenticated API that accepts the visit UUID as an idempotency key. Then schedule background retries with backoff so uploads can finish after the agent locks the phone.

Built with Codex. The [storefront](lib/street.dart) is drawn in Flutter and DM Sans is bundled under the [OFL](assets/OFL.txt).
