megiphone-backup 2.0.0  (separate from megahy-backup for Android)
Copy the photos and videos from an iPhone/iPad to your Windows PC over USB.

NEW IN 2.0.0
 - The window is now a page in your web browser, like megahy-backup. Double-click
   START-megiphone-backup.cmd and your default browser opens the page.
 - It runs only on this PC (address 127.0.0.1, a random free port, plus a private
   one-time key in the link). Nothing is reachable from the network or the internet.
   Closing the tab does not stop it: press Quit on the page (it also stops by itself
   after 15 minutes without the page open, if no copy is running).
 - Same navy/blue design, drawn icons, thick progress bar, Light/Dark, English/Arabic.
   The page resizes with the browser window and stays sharp at any zoom.
 - Same engine and features as 1.5.0. Nothing else changed.
 - The old WinForms window is still in megiphone-gui.ps1 (run megiphone-backup.ps1 without -Web).

NEW IN 1.5.0
 - Back to the navy/blue color scheme from 1.2.0 (Marwan's pick), keeping the drawn
   icons, the thick rounded progress bar with the percent inside, and both themes.
 - The window can now be resized and maximized; cards, the progress bar and the log
   grow with it (minimum size kept so nothing crushes).
 - Text is sharper on high-resolution screens (the app now declares itself DPI-aware and draws text with ClearType).
 - BUILD-EXE.cmd makes a single megiphone-backup.exe (see below).
 - No feature changes; everything from 1.4.0 works the same.

NEW IN 1.3.0
 - Restyled to Marwan's color palette (Seedling, Sow, Redwood, Terracotta, Rainfall,
   Foliage, Sprout, Mist, Pebble) in both Dark and Light themes.
 - Drawn icons on every button (play, pause, stop, folder, clock, arrows, sun, globe) - no emoji fonts needed.
 - New progress bar: thicker, fully rounded, palette colors, with the percent shown inside it.
 - No feature changes; everything from 1.2.0 works the same.

NEW IN 1.2.0
 - New premium look: dark gradient background, rounded cards, colored buttons,
   big colored counters (Copied / Unchanged / Failed), console-style log.
 - Light/Dark toggle button (top right). Dark is the default.
 - Fixed the Arabic interface under Windows PowerShell (file encoding).

NEW IN 1.1.0 (matches megahy-backup rc6 where the iPhone allows it)
 - Choose which camera folders to copy (Folders... button).
 - Time-left estimate while copying.
 - "Unchanged" counter for files already backed up.
 - Saved profiles (destination + choices under a name).
 - report.json next to REPORT.txt.
 - Daily scheduled backup (Task Scheduler, 9 pm) and a button to remove it.
 - Copy back to iPhone (experimental).
 - Dark mode.
 - "Get Apple Devices app" button (opens the Microsoft Store page).
 - Keeps the PC awake while copying.

BEFORE YOU START (once)
 1. Install "Apple Devices" from the Microsoft Store (or iTunes). This gives Windows the Apple USB driver.
    The "Get Apple Devices app" button in the tool opens the right Store page.
 2. Plug the iPhone in with a USB cable and UNLOCK it.
 3. Tap "Trust" / "Allow" on the iPhone. If asked about transferring photos, allow it.
 4. If you use iCloud Photos: on the iPhone go to Settings > Photos and choose "Download and Keep Originals",
    then wait for it to finish. Otherwise only small "optimized" copies are on the phone and only those can be copied.

MAKE A SINGLE .EXE (optional)
 Double-click BUILD-EXE.cmd. It needs internet once (it installs the free ps2exe builder from the PowerShell
 Gallery) and makes megiphone-backup.exe in the same folder. The .exe is unsigned: Windows SmartScreen may show
 "Windows protected your PC" and some antivirus tools flag script-made .exe files. Build it yourself from the
 files in this folder so you know what is inside. You can also skip the .exe and use START-megiphone-backup.cmd.

HOW TO USE
 1. Double-click START-megiphone-backup.cmd.
 2. Pick the folder to save to (Browse). Choose Photos / Videos / Edit files / Record SHA-256 hashes.
    Optionally: Folders... to copy only some camera folders; type a profile name and Save to keep your choices.
 3. Press Start backup. You can Pause or Stop. Run it again later: files already copied are skipped ("Unchanged").
 4. When it ends, open the folder and read REPORT.txt (what worked, what failed) and report.json.

SCHEDULED BACKUP
 Press "Daily 9 pm" to register a daily backup in Task Scheduler (runs headless with the current Save-to folder,
 only when the iPhone is connected and unlocked). "No schedule" removes it.

COPY BACK TO IPHONE (experimental)
 Copies a folder from the PC into the iPhone's DCIM as a folder named megiphone-restore-<date>.
 Not every iPhone accepts files from a PC. The tool reports when it cannot confirm all files arrived.
 Photos copied this way may not appear inside the Photos app the way synced photos do. Check the phone.

WHAT IT SAVES
 Photos and videos in the iPhone camera roll (DCIM). Original dates are kept. The size is checked against what the
 iPhone reports, and a SHA-256 hash of every saved file is written to manifest.jsonl (this detects later corruption;
 Windows cannot get a checksum from the iPhone itself, so open a few files to confirm). Files are written as .part first
 and renamed only when complete. A stopped or interrupted run continues where it left off, file by file
 (a half-copied file is copied again from the start; the iPhone does not let a PC resume inside a file).

WHAT IT CANNOT DO (Apple does not allow it over a cable)
 - Messages (SMS/iMessage), contacts, call history, notes, passwords, app data, WhatsApp chats, settings.
 - Wi-Fi backup (the Android tool can do this over ADB; an iPhone gives a PC no Wi-Fi file access).
 - Proving the copy identical to the original (no checksum from the iPhone; sizes are compared and hashes of the
   saved files are recorded instead).
 - Resuming a half-copied file from the middle (file is re-copied).
 This is NOT a backup you can restore to a phone. Before erasing an iPhone also make an Apple Devices/iTunes
 backup or an iCloud backup.
 If the iPhone is set to "Transfer to Mac or PC: Automatic", it may convert HEIC to JPG while sending. Then file
 sizes differ from what the phone reported. That is normal and is noted in the report, not treated as an error.
 Photos that exist only in iCloud (not on the phone) cannot be copied.

TIPS
 - Use a different Save-to folder for each iPhone/iPad (Windows shows every iPhone as "Apple iPhone"). The tool never
   overwrites a different file with the same name; it saves it as IMG_0001_2.HEIC.
 - If the cable is pulled out, the tool stops and says so. Reconnect, unlock, press Start: finished files are skipped.

COMMAND LINE (for power users and testing)
 powershell -NoProfile -ExecutionPolicy Bypass -STA -File megiphone-backup.ps1 -NoGui -Destination D:\Backups
   [-IncludeFolders 100APPLE,101APPLE] [-Profile work] [-Schedule 21:00 | -Schedule off] [-Restore <folder>]
   [-NoPhotos] [-NoVideos] [-NoAAE] [-NoVerify] [-Lang ar]

PRIVACY: nothing is sent anywhere. No internet connection is used (except the Store button you press yourself).

اللغة العربية: اضغط زر "العربية" في أعلى البرنامج. يلزم تثبيت Apple Devices أو iTunes، وفتح قفل الآيفون والضغط على "الوثوق".
يتم نسخ الصور والفيديوهات فقط (لا رسائل ولا جهات اتصال ولا بيانات تطبيقات). الجديد في ١.١.٠: اختيار المجلدات، تقدير الوقت المتبقي،
عدّاد "بدون تغيير"، ملفات إعدادات محفوظة، نسخ مجدول يوميًا، وضع داكن، ونسخ تجريبي إلى الآيفون.

License: GPL-3.0-or-later. Copyright (C) 2026 Marwan Megahy.
This program is free software: you can redistribute it and/or modify it under the terms of the GNU General
Public License as published by the Free Software Foundation, either version 3 of the License, or (at your
option) any later version. It is distributed WITHOUT ANY WARRANTY. See https://www.gnu.org/licenses/gpl-3.0.html
