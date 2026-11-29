# Mobile backup app: solo sprint plan
24 Nov 2026 · Rakshith

About 12 weeks: 2-week sprints, roughly 10 hours a week. Android to USB/SD/folder first, desktop Wi-Fi receiver last. Usable, verified backup and restore after Sprint 2.

**Supports:** Android 12 (API 31, `minSdk 31`) and newer.
**Status:** Sprint 0 in progress. Toolchain, scaffold and spike code done; spikes not yet run on a phone.
All seven proposed changes were accepted on 24 Nov 2026, along with the gaps found in review. Both are merged into the sprints below.

## Sprint 0: Setup and spikes (about 4 days)
- [x] One Flutter project (`app/`) with a `core/` folder for shared code (manifest, models). Kotlin does copy and hash. One repo, no CI.
- [ ] Spike 1: read media, with all-files access and via MediaStore; pick a folder via the SAF tree picker. Check that photo GPS survives (`ACCESS_MEDIA_LOCATION`, original bytes).
- [ ] Spike 2: in Kotlin, copy a large video to USB over OTG while hashing it. Measure MB/s. Check the app can reopen the drive after eject and replug.
- **Done when:** both spikes work on your own phone and the copy speed is acceptable.
- **Results, 29 Nov 2026** (vivo I2508, Android 16 / API 36):
  - Permissions: all-files access and all media permissions, including `ACCESS_MEDIA_LOCATION`, granted. Photos: "Allow all" chosen.
  - Scan: MediaStore 3,629 images (6.9 GB), 343 videos (48.9 GB), 7,258 audio (8.1 GB). Path walk 15,015 files, 66.4 GB, **0 unreadable**.
  - GPS: pass. Path, MediaStore and original reads all keep GPS with identical SHA-256.
  - Not yet run: SAF picker, USB copy, verify after replug.
  - Largest video is 9.0 GB, so the USB drive must be exFAT, not FAT32. A full backup needs about 70 GB free.

## Sprint 1: Scan
- [ ] Permissions: `MANAGE_EXTERNAL_STORAGE` plus `ACCESS_MEDIA_LOCATION`, with a permission-denied screen. This does not open other apps' `Android/data`.
- [ ] Scan photos, videos, audio, plus chosen folders (WhatsApp's `Android/media` folder, Downloads). List folders by path; SAF blocks picking Downloads and some roots.
- [ ] SQLite table of path, size, modified time, hash, status. Hashing happens during copy (Sprint 2).
- [ ] Record every unreadable file; denied or partial access blocks green.
- [ ] Simple UI: counts, total size, progress.
- [ ] All source access goes through one read-only class, as all-files access also allows writing. Grep check that nothing else touches source files.
- **Done when:** the whole phone scans without a crash.

## Sprint 2: Copy, verify, restore, safe to reset (MVP)
- [ ] Choose a destination with SAF (USB-OTG, SD card, folder).
- [ ] Check the destination: FAT32 4 GB limit, rejected filename characters, names differing only by case, free space.
- [ ] Copy in Kotlin, hashing the source while copying; `fsync` each file.
- [ ] Basic foreground service with a notification, so a screen lock does not kill the copy.
- [ ] Incremental: skip files already verified in the manifest and unchanged.
- [ ] Write `manifest.json` to the destination, including modified times. Write safely (temporary file, then rename where supported) and recover from a half-written one.
- [ ] Verify in a separate pass after eject and replug: re-read each copy, hash it, compare with the source hash.
- [ ] Rescan before showing green; any added or changed file clears it.
- [ ] "Safe to reset" screen: green only if every in-scope file matches; list any that don't. Say that it covers scanned files only, and show a checklist: WhatsApp chats, contacts, SMS, call logs, 2FA apps, Signal, banking apps, game saves.
- [ ] Basic restore: copy back from the manifest, verify hashes, re-apply modified times. Never overwrite an existing file.
- **Done when:** you can copy the phone to USB, trust the green result, and restore a test set with matching hashes and times. Do this before resetting anything.

## Sprint 3: Reliability
- [ ] Resume and retry within large files.
- [ ] Pause and cancel; handle the drive being unplugged.
- [ ] Handle foreground service time limits (Android 15: about 6 hours a day for `dataSync` when targeting it).
- [ ] Test on Android 12 and the newest version available (an emulator is fine for versions you have no phone for).
- **Done when:** a multi-GB copy survives a screen lock and an unplug-replug.

## Sprint 4: PC receiver and Wi-Fi
- [ ] Dart command-line receiver: local HTTPS server, QR pairing code in the terminal.
- [ ] Pin the self-signed certificate via the QR code.
- [ ] Phone scans the QR code and uploads, with chunked resume.
- [ ] Receiver re-hashes each file and returns the manifest to the same safe-to-reset screen.
- **Done when:** a phone-to-PC Wi-Fi backup verifies green.

## Sprint 5: Packaging and polish
- [ ] Android: signed APK, no Play Store.
- [ ] Windows and Ubuntu: receiver as a compiled Dart binary, no installers.
- [ ] README with usage and restore steps, and a "before you reset" checklist.
- **Done when:** installable on a fresh PC and phone from the README alone.

## Proposed changes
None open.

## Machine, checked 24 Nov 2026
Ubuntu 22.04.5. Flutter 3.29.2 at `/opt/flutter`. JDK 17 at `~/Android/jdk-17`, Android SDK (API 35, NDK, CMake) at `~/Android/Sdk`; both user-local, system Java 11 untouched. 26 GB free. `flutter doctor` passes for Android; Linux desktop toolchain is missing and not needed.

Before building, run: `export JAVA_HOME=~/Android/jdk-17 ANDROID_HOME=~/Android/Sdk PATH=$PATH:~/Android/Sdk/platform-tools`

## Next
1. Connect the phone (USB debugging on) and install the release APK. Note its Android version.
2. Run the spike buttons in order and record the results here, including MB/s.
3. Tick the spikes only if they pass on the phone.
