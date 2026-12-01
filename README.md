# megiphone-backup

Copy photos and videos from an iPhone or iPad to a Windows PC over a USB cable.
Free and open source (GPL-3.0). Version 1.4.0.

## What it does

- Copies the camera roll (DCIM): photos and videos, keeping the original folder structure and file dates.
- Selective copy: by type (photos / videos / edit files) or by camera folder.
- Incremental backup: files already backed up are skipped ("Unchanged"), so reruns are fast.
- Pause, resume and stop; continues where it stopped after an interruption or an unplugged cable.
- Records a SHA-256 hash of every saved file (manifest.jsonl) and writes REPORT.txt and report.json for each run.
- Saved profiles, time-left estimate, optional daily scheduled backup, dark and light themes, English and Arabic interface.
- Optional: copy files back to the iPhone (experimental).
- One click opens the Apple Devices app page in the Microsoft Store (the required Apple USB driver).

## What it cannot do

Windows can only read an iPhone's photos and videos over USB. This tool cannot copy:

- Messages (SMS/iMessage), contacts, call history, notes, passwords, app data, WhatsApp chats or settings.
- Wi-Fi backup: iOS gives a PC no Wi-Fi file access.
- It is not a restorable full backup. Before erasing an iPhone, also make an Apple Devices / iTunes backup or an iCloud backup.
- Photos that exist only in iCloud (not on the device) cannot be copied. On the iPhone, set Settings > Photos > "Download and Keep Originals" first.

Windows cannot read a checksum from an iPhone, so a copy cannot be proven identical to the original. The tool
checks each file's size against what the iPhone reports and records a SHA-256 of every saved file so later
corruption can be detected. Open a few files to confirm.

If the iPhone is set to "Transfer to Mac or PC: Automatic", it may convert HEIC to JPG while sending. File
sizes then differ from what the phone reported; this is normal and is noted in the report, not treated as an error.

## Requirements

- Windows 10 or 11.
- The "Apple Devices" app from the Microsoft Store (or iTunes), which installs Apple's USB driver.
- An iPhone or iPad with a USB cable; unlock it and tap "Trust" / "Allow".

## Install

1. Download `megiphone-backup-1.4.0-windows.zip` from the latest release (also in `release/`).
2. Unzip it anywhere.
3. Double-click `START-megiphone-backup.cmd`.

## Use

1. Plug in and unlock the iPhone, then tap Trust.
2. Choose the destination folder and the types or camera folders to copy.
3. Press "Start backup". Rerun it any time; finished files are skipped.
4. Read REPORT.txt in the backup folder for what worked and what needs a check.

Tip: use a different destination folder for each device - Windows shows every iPhone as "Apple iPhone".
The tool never overwrites a different file with the same name; it saves it as `IMG_0001_2.HEIC`.

## Command line

```
powershell -NoProfile -ExecutionPolicy Bypass -STA -File megiphone-backup.ps1 -NoGui -Destination D:\Backups
  [-IncludeFolders 100APPLE,101APPLE] [-Profile work] [-Schedule 21:00 | -Schedule off] [-Restore <folder>]
  [-NoPhotos] [-NoVideos] [-NoAAE] [-NoVerify] [-Lang ar]
```

## Screenshots

![Interface mockup](screenshots/window-mockup.png)

*Interface mockup - an illustrative render of the main window layout, not a screenshot.*

## Privacy

Nothing is sent anywhere. No internet connection is used, except the Microsoft Store button you press yourself.

## License

GPL-3.0-or-later. Copyright (C) 2026 Marwan Megahy. See [LICENSE](LICENSE).
