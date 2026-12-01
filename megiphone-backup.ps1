<#
 megiphone-backup 2.0.0  -  copy photos and videos from an iPhone/iPad to a Windows PC over USB.
 Copyright (C) 2026 Marwan Megahy. License: GPL-3.0.
 Separate from megahy-backup (Android). Needs Apple's USB driver (Apple Devices app or iTunes).
 2.0.0: the window is now a local web page (opens in your browser, like megahy-backup). Same engine and features. Listens on 127.0.0.1 only.
 1.5.0: sharper text (DPI-aware, ClearType); real .exe build script; resizable window; back to the 1.2.0 navy/blue color scheme (Marwan's pick), keeping the drawn icons,
        the thick rounded progress bar with percent, and both themes. No feature changes.
 1.4.0: restyled to Marwan's second palette (deep teal 0A3033, darker teal 072123, mint 1DE8B1,
        pale mint CCFFE3, near-white F6FCFF) in both themes. No feature changes.
 1.3.0: restyled to Marwan's brand palette (Seedling/Sow/Redwood/Terracotta/Rainfall/Foliage/Sprout/Mist/Pebble)
        in both dark and light themes. No feature changes.
 1.2.0: premium dark UI (gradient background, cards, colored counters) with light toggle;
        fixed UTF-8 BOM so the Arabic UI shows correctly under Windows PowerShell 5.1.
 1.1.0 brings it level with megahy-backup v0.4.0-rc6 where iOS allows:
   folder selection, time-left estimate, unchanged counter, saved profiles,
   report.json, scheduled backups, copy-back-to-iPhone (experimental),
   keep PC awake, dark mode, one-click Apple Devices install.
 Headless/test options: -NoGui -Destination <folder> [-Simulate <folder acting as a phone>]
#>
param(
  [switch]$NoGui,
  [string]$Destination = '',
  [string]$Simulate = '',
  [switch]$NoVideos,
  [switch]$NoPhotos,
  [switch]$NoAAE,
  [switch]$NoVerify,
  [string]$Lang = 'en',
  [string]$IncludeFolders = '',   # comma-separated DCIM subfolder names; empty = all
  [string]$Restore = '',          # local file/folder to copy back onto the iPhone (experimental)
  [string]$Profile = '',          # named profile: load its settings, save back after the run
  [string]$Schedule = '',         # 'HH:mm' registers a daily scheduled backup, 'off' removes it
  [switch]$Dark,                  # (old WinForms window only)
  [switch]$Web,                   # 2.0.0: local web interface in the browser (127.0.0.1 only)
  [int]$Port = 0,                 # web: fixed port (default: random free port)
  [switch]$NoBrowser,             # web: do not open the browser automatically
  [string]$WebInfoFile = ''       # web: write the page address to this file (tests)
)
$ErrorActionPreference = 'Stop'
$script:Version = '2.0.0'
$script:Stop = $false
$script:Paused = $false
$script:Sim = ($Simulate -ne '')
$script:Dark = [bool]$Dark
$PhotoExt = 'jpg','jpeg','heic','heif','png','gif','tif','tiff','dng','webp','bmp'
$VideoExt = 'mov','mp4','m4v','3gp'
$EditExt  = 'aae'

$T = @{
 en = @{
  title='megiphone-backup'; sub='Copy iPhone photos and videos to this PC'; dest='Save to'; browse='Browse...';
  photos='Photos'; videos='Videos'; aae='Edit files (.AAE)'; verify='Record SHA-256 hashes';
  start='Start backup'; pause='Pause'; resume='Resume'; stop='Stop'; open='Open folder'; lang='العربية';
  folders='Folders...'; allFolders='All camera folders'; dark='Dark mode';
  profile='Profile'; saveProfile='Save'; schedule='Daily 9 pm'; unschedule='No schedule';
  restoreBtn='Copy back to iPhone (experimental)'; installApple='Get Apple Devices app';
  ok='Copied'; unchanged='Unchanged'; failed='Failed'; left='left'; calculating='calculating';
  note="Only photos and videos can be copied. Not SMS, contacts, apps, or app data. Use iTunes/Apple Devices backup for those.";
  nodev='No iPhone found. 1) Plug in with a USB cable. 2) Unlock the iPhone. 3) Tap Trust / Allow on the iPhone. 4) Install Apple Devices (Microsoft Store) or iTunes if you have not.';
  empty='iPhone found but its photos are not visible. Unlock it and tap Trust / Allow, then press Start again.';
  pickFolders='Choose which camera folders to copy:';
  restorePick='Choose a file or folder to copy back onto the iPhone (it lands in DCIM on the phone).';
  restoreDone='Copy-back finished. Check the iPhone Photos/Files app. Experimental: not every iPhone accepts files from a PC.';
  scheduledOk='A daily backup at 9 pm was scheduled in Task Scheduler (runs even if the window is closed, when the iPhone is connected).';
  scheduledOff='The scheduled backup was removed.';
 }
 ar = @{
  title='megiphone-backup'; sub='انسخ صور وفيديوهات الآيفون إلى هذا الكمبيوتر'; dest='مكان الحفظ'; browse='استعراض...';
  photos='الصور'; videos='الفيديوهات'; aae='ملفات التعديل (.AAE)'; verify='سجّل بصمة SHA-256';
  start='ابدأ النسخ'; pause='إيقاف مؤقت'; resume='استئناف'; stop='إيقاف'; open='فتح المجلد'; lang='English';
  folders='المجلدات...'; allFolders='كل مجلدات الكاميرا'; dark='وضع داكن';
  profile='ملف الإعدادات'; saveProfile='حفظ'; schedule='يوميًا 9 مساءً'; unschedule='بدون جدولة';
  restoreBtn='نسخ إلى الآيفون (تجريبي)'; installApple='تثبيت Apple Devices';
  ok='تم النسخ'; unchanged='بدون تغيير'; failed='فشل'; left='متبقٍ'; calculating='جارٍ الحساب';
  note='يمكن نسخ الصور والفيديوهات فقط. لا يمكن نسخ الرسائل أو جهات الاتصال أو التطبيقات. استخدم نسخة iTunes/Apple Devices لهذه.';
  nodev='لم يتم العثور على آيفون. 1) وصّل الكابل. 2) افتح قفل الآيفون. 3) اضغط "الوثوق/السماح" على الآيفون. 4) ثبّت Apple Devices من متجر مايكروسوفت أو iTunes.';
  empty='تم العثور على الآيفون لكن الصور غير ظاهرة. افتح القفل واضغط "الوثوق/السماح" ثم اضغط ابدأ.';
  pickFolders='اختر مجلدات الكاميرا التي تريد نسخها:';
  restorePick='اختر ملفًا أو مجلدًا لنسخه إلى الآيفون (يصل إلى DCIM في الهاتف).';
  restoreDone='انتهى النسخ إلى الآيفون. افحص تطبيق الصور/الملفات. تجريبي: ليس كل آيفون يقبل ملفات من الكمبيوتر.';
  scheduledOk='تمت جدولة نسخة يومية الساعة 9 مساءً في جدول مهام ويندوز.';
  scheduledOff='تمت إزالة النسخة المجدولة.';
 }
}
function L($k){ $T[$script:Lang][$k] }
$script:Lang = $Lang

$script:Log = { param($m) Write-Host $m }
function Say($m){ & $script:Log ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
function Pump { if ($script:WebMode) { Service-Web } elseif (-not $NoGui -and -not $Web) { [System.Windows.Forms.Application]::DoEvents() } }

# ---------- keep the PC awake while copying ----------
$script:IsWin = ($PSVersionTable.PSEdition -ne 'Core') -or $IsWindows
function Set-StayAwake([bool]$on){
  if (-not $script:IsWin) { return }
  try {
    if (-not ('MegiphoneAwake' -as [type])) {
      Add-Type -TypeDefinition 'using System;using System.Runtime.InteropServices;public class MegiphoneAwake{[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);}'
    }
    if ($on) { [MegiphoneAwake]::SetThreadExecutionState(0x80000003) | Out-Null }  # ES_CONTINUOUS | ES_SYSTEM_REQUIRED
    else     { [MegiphoneAwake]::SetThreadExecutionState(0x80000000) | Out-Null }  # ES_CONTINUOUS (back to normal)
  } catch {}
}

# ---------- profiles ----------
# When compiled to an .exe, $PSScriptRoot is empty: use the folder of the running program instead.
$script:AppDir = $PSScriptRoot
$script:AppExe = ''
if (-not $script:AppDir) {
  try { $script:AppExe = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName; $script:AppDir = Split-Path -Parent $script:AppExe } catch { $script:AppDir = (Get-Location).Path }
}
function Get-ProfilePath { Join-Path $script:AppDir 'megiphone-profiles.json' }
function Read-Profiles {
  $p = Get-ProfilePath
  if (Test-Path -LiteralPath $p) { try { return (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null } }
  return $null
}
function Save-Profile($name,$settings){
  $all = Read-Profiles
  if ($null -eq $all) { $all = New-Object psobject }
  $all | Add-Member -NotePropertyName $name -NotePropertyValue $settings -Force
  Set-Content -LiteralPath (Get-ProfilePath) -Value ($all | ConvertTo-Json -Depth 5) -Encoding UTF8
}

# ---------- device layer ----------
function New-Node($name,$isFolder,$size,$mod,$raw){ @{Name=$name;IsFolder=$isFolder;Size=[int64]$size;Mod=$mod;Raw=$raw} }

function Get-DeviceRoot {
  if ($script:Sim) {
    if (-not (Test-Path -LiteralPath $Simulate)) { return $null }
    return @{ Name = 'Simulated iPhone'; Node = (New-Node 'Internal Storage' $true 0 $null (Get-Item -LiteralPath $Simulate)) }
  }
  $shell = New-Object -ComObject Shell.Application
  $pc = $shell.NameSpace(17)
  foreach ($it in $pc.Items()) {
    if ($it.Name -match 'iPhone|iPad|iPod|Apple') {
      $f = $it.GetFolder
      if ($null -eq $f) { continue }
      $internal = $null
      foreach ($c in $f.Items()) { $internal = $c; break }
      if ($null -eq $internal) { return @{ Name=$it.Name; Node=$null } }
      return @{ Name=$it.Name; Node=(New-Node $internal.Name $true 0 $null $internal) }
    }
  }
  return $null
}

function Test-DeviceAlive {
  if ($script:Sim) { return ((Test-Path -LiteralPath $Simulate) -and -not (Test-Path -LiteralPath (Join-Path ([IO.Path]::GetTempPath()) 'megiphone-sim-unplug'))) }
  try { $d = Get-DeviceRoot; return ($null -ne $d) } catch { return $false }
}

function Get-Children($node){
  $out = New-Object System.Collections.ArrayList
  if ($script:Sim) {
    foreach ($c in Get-ChildItem -LiteralPath $node.Raw.FullName -Force | Sort-Object Name) {
      [void]$out.Add((New-Node $c.Name $c.PSIsContainer $(if($c.PSIsContainer){0}else{$c.Length}) $c.LastWriteTime $c))
    }
  } else {
    $f = $node.Raw.GetFolder
    if ($null -eq $f) { return $out }
    foreach ($c in $f.Items()) {
      $leaf = $c.Name
      try { $p = Split-Path -Leaf $c.Path; if ($p -and $p -match '\.') { $leaf = $p } } catch {}
      $mod = $null; try { $mod = [datetime]$c.ModifyDate } catch {}
      $sz = 0; try { $sz = [int64]$c.Size } catch {}
      [void]$out.Add((New-Node $leaf $c.IsFolder $sz $mod $c))
    }
  }
  return ,$out
}

# Top-level camera folders inside DCIM (for folder selection)
function Get-DcimFolders($dev){
  $root = $dev.Node
  foreach ($c in (Get-Children $root)) {
    if ($c.IsFolder -and $c.Name -eq 'DCIM') {
      $names = New-Object System.Collections.ArrayList
      foreach ($d in (Get-Children $c)) { if ($d.IsFolder) { [void]$names.Add($d.Name) } }
      return ,@($names | Sort-Object)
    }
  }
  return ,@()
}

function Test-FileUnlocked($path){
  # The Windows shell keeps the file open while the iPhone is still sending it.
  try { $fs = [IO.File]::Open($path, 'Open', 'Read', 'None'); $fs.Close(); return $true } catch { return $false }
}

# Copies one file from the device. Returns the final path (extension may change if the iPhone converts HEIC to JPG).
function Copy-FromDevice($node,$target){
  $dir = Split-Path -Parent $target
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $recvExt = [IO.Path]::GetExtension($target)
  $part = $target + '.part'
  if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force }
  if ($script:Sim) {
    if (Test-Path -LiteralPath (Join-Path ([IO.Path]::GetTempPath()) 'megiphone-sim-unplug')) { throw 'DEVICE_GONE' }
    if ($script:SimFail -and $node.Name -eq $script:SimFail) { throw 'simulated transfer error' }
    if ($script:SimUnplug -and $node.Name -eq $script:SimUnplug) { New-Item -ItemType File -Path (Join-Path ([IO.Path]::GetTempPath()) 'megiphone-sim-unplug') -Force | Out-Null; throw 'DEVICE_GONE' }
    if ($script:SimTrunc -and $node.Name -eq $script:SimTrunc) {
      $b = [IO.File]::ReadAllBytes($node.Raw.FullName); [IO.File]::WriteAllBytes($part, $b[0..([math]::Floor($b.Length/2))])
    } elseif ($script:SimConvert -and $node.Name -eq $script:SimConvert) {
      [IO.File]::WriteAllBytes($part, [byte[]](1..20)); $recvExt = '.jpg'
    } else { Copy-Item -LiteralPath $node.Raw.FullName -Destination $part -Force }
  } else {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('megiphone-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
      $shell = New-Object -ComObject Shell.Application
      # CopyHere returns before the transfer finishes. 4=no progress UI, 16=yes to all, 512=no confirm, 1024=no error UI.
      $shell.NameSpace($tmp).CopyHere($node.Raw, (4 -bor 16 -bor 512 -bor 1024))
      $started = Get-Date
      $limit = 120 + [math]::Min(3600, ($node.Size / 1MB) * 3)
      $lastLen = -1; $same = 0; $got = $null; $lastAlive = Get-Date
      while (((Get-Date) - $started).TotalSeconds -lt $limit) {
        Start-Sleep -Milliseconds 400; Pump
        if ($script:Stop) { throw 'stopped' }
        $fs = Get-ChildItem -LiteralPath $tmp -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($fs) {
          if ($fs.Length -eq $lastLen -and $fs.Length -gt 0 -and (Test-FileUnlocked $fs.FullName)) { $same++ } else { $same = 0; $lastLen = $fs.Length }
          if ($same -ge 2) { $got = $fs; break }
        }
        if (((Get-Date) - $lastAlive).TotalSeconds -ge 4) {
          $lastAlive = Get-Date
          if (-not (Test-DeviceAlive)) { throw 'DEVICE_GONE' }
        }
      }
      if (-not $got) {
        if (-not (Test-DeviceAlive)) { throw 'DEVICE_GONE' }
        throw 'timeout: the iPhone did not send the file (is it still unlocked?)'
      }
      $recvExt = $got.Extension
      Move-Item -LiteralPath $got.FullName -Destination $part -Force
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
  }
  if ((Get-Item -LiteralPath $part).Length -le 0 -and $node.Size -gt 0) { Remove-Item -LiteralPath $part -Force; throw 'received an empty file' }
  # if the iPhone converted the format, keep the real extension so the file opens correctly
  $final = $target
  if ($recvExt -and ($recvExt.ToLower() -ne [IO.Path]::GetExtension($target).ToLower())) { $final = [IO.Path]::ChangeExtension($target, $recvExt) }
  $final = Get-FreePath $final
  Move-Item -LiteralPath $part -Destination $final
  if ($node.Mod) { try { (Get-Item -LiteralPath $final).LastWriteTime = $node.Mod } catch {} }
  return $final
}

# never overwrite an existing different file: add _2, _3 ...
function Get-FreePath($p){
  if (-not (Test-Path -LiteralPath $p)) { return $p }
  $d = Split-Path -Parent $p; $n = [IO.Path]::GetFileNameWithoutExtension($p); $e = [IO.Path]::GetExtension($p)
  foreach ($k in 2..9999) { $c = Join-Path $d ("{0}_{1}{2}" -f $n,$k,$e); if (-not (Test-Path -LiteralPath $c)) { return $c } }
  throw 'too many duplicate names'
}

# ---------- scan ----------
function Get-AllFiles($root,$wantExt,$onlyFolders){
  $files = New-Object System.Collections.ArrayList
  $stack = New-Object System.Collections.Stack
  $stack.Push(@{Node=$root;Rel=''})
  while ($stack.Count -gt 0) {
    $cur = $stack.Pop(); Pump
    foreach ($c in (Get-Children $cur.Node)) {
      $rel = if ($cur.Rel) { $cur.Rel + '\' + (Safe-Name $c.Name) } else { Safe-Name $c.Name }
      if ($c.IsFolder) {
        # folder selection applies to the folders directly under DCIM
        if ($onlyFolders -and $cur.Rel -eq '' -and ($onlyFolders -notcontains $c.Name)) { continue }
        $stack.Push(@{Node=$c;Rel=$rel})
      }
      else {
        $ext = ([IO.Path]::GetExtension($c.Name)).TrimStart('.').ToLower()
        if ($wantExt -contains $ext) { [void]$files.Add(@{Node=$c;Rel=$rel;Ext=$ext}) }
      }
    }
  }
  return ,@($files | Sort-Object { $_.Rel })
}

function Safe-Name($s){ ($s -replace '[\\/:*?"<>|]','_').Trim() }

function Format-Eta($seconds){
  if ($null -eq $seconds) { return (L 'calculating') }
  $s = [int][math]::Round($seconds)
  if ($s -lt 60) { return "$s sec" }
  if ($s -lt 3600) { return ("{0} min {1} sec" -f [math]::Floor($s/60), ($s % 60)) }
  return ("{0} h {1} min" -f [math]::Floor($s/3600), [math]::Floor(($s % 3600)/60))
}

# ---------- main backup ----------
function Invoke-Backup($dest,$usePhotos,$useVideos,$useAAE,$hashes,$onlyFolders,$onProgress){
  $dev = Get-DeviceRoot
  if ($null -eq $dev) { return @{ok=$false; msg=(L 'nodev')} }
  if ($null -eq $dev.Node) { return @{ok=$false; msg=(L 'empty')} }
  $want = @(); if($usePhotos){$want+=$PhotoExt}; if($useVideos){$want+=$VideoExt}; if($useAAE){$want+=$EditExt}
  if ($want.Count -eq 0) { return @{ok=$false; msg='Nothing selected.'} }
  Say ("Device: " + $dev.Name)
  $root = $dev.Node
  $dcim = $null
  foreach ($c in (Get-Children $root)) { if ($c.IsFolder -and $c.Name -eq 'DCIM') { $dcim = $c } }
  if ($null -eq $dcim) { return @{ok=$false; msg=(L 'empty')} }
  if ($onlyFolders) { Say ('Folders: ' + ($onlyFolders -join ', ')) } else { Say 'Folders: all' }
  Say 'Scanning photos and videos...'
  $files = Get-AllFiles $dcim $want $onlyFolders
  $total = $files.Count
  Say "Found $total file(s)."
  $base = Join-Path $dest ('megiphone-backup\' + (Safe-Name $dev.Name))
  New-Item -ItemType Directory -Path $base -Force | Out-Null
  $manifestPath = Join-Path $base 'manifest.jsonl'
  $known = @{}
  if (Test-Path -LiteralPath $manifestPath) {
    foreach ($ln in Get-Content -LiteralPath $manifestPath -Encoding UTF8) {
      try { $o = $ln | ConvertFrom-Json; if ($o.status -eq 'ok' -and $o.src) { $known[$o.src] = $o } } catch {}
    }
  }
  $runStart = Get-Date
  $stats = @{total=$total; ok=0; skipped=0; failed=0; bytes=[int64]0; converted=0; sizeWarn=0}
  $failures = New-Object System.Collections.ArrayList
  $warns = New-Object System.Collections.ArrayList
  $disconnected = $false
  # time-left estimate: total bytes on the phone vs bytes already processed this run
  $totalBytes = [int64]0; foreach ($f in $files) { $totalBytes += [int64]$f.Node.Size }
  $doneBytes = [int64]0
  $rateStart = Get-Date
  $i = 0
  foreach ($f in $files) {
    $i++
    while ($script:Paused -and -not $script:Stop) { Start-Sleep -Milliseconds 200; Pump }
    if ($script:Stop) { Say 'Stopped by user.'; break }
    $src = 'DCIM\' + $f.Rel
    $target = Join-Path $base $src
    $modIso = if ($f.Node.Mod) { $f.Node.Mod.ToString('o') } else { '' }
    $rec = @{ src=$src; name=$f.Node.Name; deviceSize=$f.Node.Size; deviceMod=$modIso; when=(Get-Date).ToString('o') }
    $elapsed = ((Get-Date) - $rateStart).TotalSeconds
    $eta = $null
    if ($elapsed -gt 2 -and $doneBytes -gt 0 -and $totalBytes -gt $doneBytes) {
      $rate = $doneBytes / $elapsed
      if ($rate -gt 0) { $eta = ($totalBytes - $doneBytes) / $rate }
    }
    # Already backed up? Only if the same file (same path, size and date) was copied before and is still on disk.
    if ($known.ContainsKey($src)) {
      $k = $known[$src]; $kp = Join-Path $base $k.path
      if ((Test-Path -LiteralPath $kp) -and ((Get-Item -LiteralPath $kp).Length -eq [int64]$k.size) -and ([int64]$k.deviceSize -eq $f.Node.Size) -and ($k.deviceMod -eq $modIso)) {
        $stats.skipped++; $doneBytes += [int64]$f.Node.Size
        & $onProgress $i $total $stats $f.Node.Name 'skipped' $eta
        continue
      }
    }
    try {
      $done = $false; $err = ''; $final = $null; $len = 0; $mismatch = $false
      foreach ($try in 1..3) {
        try {
          $final = Copy-FromDevice $f.Node $target
          $len = (Get-Item -LiteralPath $final).Length
          $sameExt = ([IO.Path]::GetExtension($final).ToLower() -eq [IO.Path]::GetExtension($target).ToLower())
          $mismatch = ($f.Node.Size -gt 0 -and $len -ne $f.Node.Size -and $sameExt)
          if ($mismatch -and $try -lt 3) { Remove-Item -LiteralPath $final -Force; $err = "size $len differs from $($f.Node.Size)"; continue }
          $done = $true; break
        } catch {
          $err = $_.Exception.Message
          if ($err -eq 'DEVICE_GONE' -or $err -eq 'stopped') { break }
          Start-Sleep -Milliseconds 700
        }
      }
      if (-not $done) {
        if ($err -eq 'DEVICE_GONE') { $disconnected = $true; Say 'iPhone disconnected.'; break }
        if ($err -eq 'stopped' -or $script:Stop) { Say 'Stopped by user.'; break }
        throw $err
      }
      $rec.path = $final.Substring($base.Length).TrimStart('\','/')
      $rec.size = $len; $rec.status = 'ok'
      if ($hashes) { $rec.sha256 = (Get-FileHash -LiteralPath $final -Algorithm SHA256).Hash.ToLower() }
      if ($mismatch) { $stats.sizeWarn++; $rec.warning = 'size differs from iPhone-reported size'; [void]$warns.Add("$src : got $len bytes, iPhone reported $($f.Node.Size)") }
      elseif ($f.Node.Size -gt 0 -and $len -ne $f.Node.Size) { $stats.converted++; $rec.note = 'format converted by the iPhone during transfer' }
      $stats.ok++; $stats.bytes += $len; $doneBytes += [int64]$f.Node.Size
      & $onProgress $i $total $stats $f.Node.Name 'ok' $eta
    } catch {
      $rec.status = 'failed'; $rec.error = $_.Exception.Message
      $stats.failed++; $doneBytes += [int64]$f.Node.Size; [void]$failures.Add("$src : $($rec.error)")
      & $onProgress $i $total $stats $f.Node.Name 'failed' $eta
    }
    Add-Content -LiteralPath $manifestPath -Value ($rec | ConvertTo-Json -Compress) -Encoding UTF8
  }
  $stopped = $script:Stop
  $attempted = $stats.ok + $stats.skipped + $stats.failed
  $notAttempted = [math]::Max(0,$total - $attempted)
  $rep = New-Object System.Collections.ArrayList
  [void]$rep.Add("megiphone-backup $($script:Version) report")
  [void]$rep.Add("Device: $($dev.Name)")
  [void]$rep.Add("Started: $($runStart.ToString('s'))   Finished: $((Get-Date).ToString('s'))")
  [void]$rep.Add("Saved to: $base")
  [void]$rep.Add("Files found on iPhone: $total")
  [void]$rep.Add("Copied this run: $($stats.ok) ($([math]::Round($stats.bytes/1MB,1)) MB)")
  [void]$rep.Add("Unchanged (already backed up, skipped): $($stats.skipped)")
  [void]$rep.Add("Failed: $($stats.failed)")
  [void]$rep.Add("Not attempted (stopped/disconnected): $notAttempted")
  if ($stats.converted -gt 0) { [void]$rep.Add("Converted by the iPhone during transfer (e.g. HEIC to JPG, size differs): $($stats.converted)") }
  if ($stats.sizeWarn -gt 0) { [void]$rep.Add("SIZE WARNINGS: $($stats.sizeWarn) file(s) copied but the size differs from what the iPhone reported. Check these files:") }
  foreach ($w in $warns) { [void]$rep.Add("  CHECK  $w") }
  if ($disconnected) { $status = 'IPHONE DISCONNECTED. Reconnect, unlock, and run again; finished files are skipped.' }
  elseif ($stopped) { $status = 'STOPPED EARLY. Run again to continue; finished files are skipped.' }
  elseif ($stats.failed -gt 0) { $status = 'FINISHED WITH GAPS. See the failed list below. Run again to retry them.' }
  elseif ($total -eq 0) { $status = 'NO PHOTOS/VIDEOS FOUND on the iPhone (or none of the selected types/folders).' }
  elseif ($stats.sizeWarn -gt 0) { $status = 'COPIED, BUT SOME FILES NEED A CHECK (see above).' }
  else { $status = 'ALL FOUND PHOTOS/VIDEOS COPIED.' }
  [void]$rep.Add("STATUS: $status")
  foreach ($x in $failures) { [void]$rep.Add("  FAILED  $x") }
  [void]$rep.Add('')
  [void]$rep.Add('About integrity: Windows cannot ask an iPhone for a checksum, so the copy cannot be proven identical to the original. The tool checks the size against what the iPhone reports and records a SHA-256 of each saved file (manifest.jsonl) so you can detect later corruption. Open a few files to confirm.')
  [void]$rep.Add('NOT included (the iPhone does not let a PC read these): SMS/iMessage, contacts, call history, app data, WhatsApp chats, notes, passwords.')
  [void]$rep.Add('This is NOT a restorable full backup. Before erasing the iPhone also make an Apple Devices/iTunes or iCloud backup.')
  [void]$rep.Add('If iCloud Photos is on with "Optimize iPhone Storage", only the lower-quality copies on the phone can be sent. Set "Download and Keep Originals" first.')
  Set-Content -LiteralPath (Join-Path $base 'REPORT.txt') -Value $rep -Encoding UTF8
  $rj = [ordered]@{
    tool='megiphone-backup'; version=$script:Version; device=$dev.Name
    started=$runStart.ToString('o'); finished=(Get-Date).ToString('o'); savedTo=$base
    found=$total; copied=$stats.ok; unchanged=$stats.skipped; failed=$stats.failed
    notAttempted=$notAttempted; converted=$stats.converted; sizeWarnings=$stats.sizeWarn
    bytesCopied=$stats.bytes; status=$status
    failures=@($failures); warnings=@($warns)
  }
  Set-Content -LiteralPath (Join-Path $base 'report.json') -Value ($rj | ConvertTo-Json -Depth 4) -Encoding UTF8
  $stats.base = $base; $stats.stopped = $stopped; $stats.disconnected = $disconnected
  return @{ok=$true; stats=$stats; base=$base; report=($rep -join "`r`n"); status=$status}
}

# ---------- copy back to the iPhone (experimental) ----------
function Invoke-Restore($localPath,$onProgress){
  $dev = Get-DeviceRoot
  if ($null -eq $dev) { return @{ok=$false; msg=(L 'nodev')} }
  if ($null -eq $dev.Node) { return @{ok=$false; msg=(L 'empty')} }
  $dcim = $null
  foreach ($c in (Get-Children $dev.Node)) { if ($c.IsFolder -and $c.Name -eq 'DCIM') { $dcim = $c } }
  if ($null -eq $dcim) { return @{ok=$false; msg=(L 'empty')} }
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $targetName = "megiphone-restore-$stamp"
  if ($script:Sim) {
    $destDir = Join-Path $Simulate "DCIM\$targetName"
    Copy-Item -LiteralPath $localPath -Destination $destDir -Recurse -Force
    $n = @(Get-ChildItem -LiteralPath $destDir -Recurse -File -ErrorAction SilentlyContinue).Count
    return @{ok=$true; count=$n; where="DCIM\$targetName"; confirmed=$true}
  }
  # stage the files in a temp folder with the final name, then hand the whole folder to the phone
  $stage = Join-Path ([IO.Path]::GetTempPath()) $targetName
  New-Item -ItemType Directory -Path $stage -Force | Out-Null
  try {
    if ((Get-Item -LiteralPath $localPath).PSIsContainer) { Copy-Item -LiteralPath (Join-Path $localPath '*') -Destination $stage -Recurse -Force }
    else { Copy-Item -LiteralPath $localPath -Destination $stage -Force }
    $want = @(Get-ChildItem -LiteralPath $stage -Recurse -File).Count
    $shell = New-Object -ComObject Shell.Application
    $ns = $shell.NameSpace($dcim.Raw.Path)
    $ns.CopyHere($stage, (4 -bor 16 -bor 512 -bor 1024))
    # wait until the phone shows the folder with a stable file count (two polls in a row)
    $started = Get-Date; $lastCount = -1; $same = 0; $seen = 0; $lastAlive = Get-Date; $confirmed = $false
    while (((Get-Date) - $started).TotalMinutes -lt 30) {
      Start-Sleep -Milliseconds 800; Pump
      if ($script:Stop) { break }
      $seen = 0
      try {
        $ns2 = $shell.NameSpace($dcim.Raw.Path)
        $fld = $ns2.ParseName($targetName)
        if ($fld) { $seen = @($fld.GetFolder.Items()).Count }
      } catch {}
      if ($seen -gt 0 -and $seen -eq $lastCount) { $same++ } else { $same = 0; $lastCount = $seen }
      if ($same -ge 2) { $confirmed = $true; break }
      if (((Get-Date) - $lastAlive).TotalSeconds -ge 5) {
        $lastAlive = Get-Date
        if (-not (Test-DeviceAlive)) { return @{ok=$false; msg='iPhone disconnected during copy-back.'; count=0; where="DCIM\$targetName"; confirmed=$false} }
      }
    }
    return @{ok=$true; count=$want; where="DCIM\$targetName"; confirmed=$confirmed}
  } finally { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
}

# ---------- scheduled daily backup (Windows Task Scheduler) ----------
function Get-ScheduleCommand($time,$dest){
  $q = '"'
  if ($script:AppExe) {
    $run = '\' + $q + $script:AppExe + '\' + $q + ' -NoGui -Destination \' + $q + $dest + '\' + $q
  } else {
    $ps1 = Join-Path $PSScriptRoot 'megiphone-backup.ps1'
    $run = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \' + $q + $ps1 + '\' + $q + ' -NoGui -Destination \' + $q + $dest + '\' + $q
  }
  return ('schtasks /Create /F /SC DAILY /ST ' + $time + ' /TN ' + $q + 'megiphone-backup daily' + $q + ' /TR ' + $q + $run + $q)
}
function Set-BackupSchedule($time,$dest){
  if ($time -eq 'off') {
    if ($script:IsWin) { schtasks /Delete /F /TN "megiphone-backup daily" 2>$null | Out-Null; return @{ok=$true; action='removed'} }
    return @{ok=$true; action='removed'; note='not Windows: nothing to remove'}
  }
  if ($time -notmatch '^([01]?\d|2[0-3]):[0-5]\d$') { return @{ok=$false; msg='Time must be HH:mm, e.g. 21:00'} }
  $cmd = Get-ScheduleCommand $time $dest
  if ($script:IsWin) {
    cmd /c $cmd | Out-Null
    if ($LASTEXITCODE -ne 0) { return @{ok=$false; msg="Task Scheduler refused (exit $LASTEXITCODE)."} }
    return @{ok=$true; action='scheduled'; time=$time}
  }
  return @{ok=$true; action='dry-run'; command=$cmd}
}

# ---------- headless ----------
if ($NoGui -or $Restore -ne '' -or $Schedule -ne '') {
  if ($env:MEGIPHONE_SIMFAIL) { $script:SimFail = $env:MEGIPHONE_SIMFAIL }
  if ($env:MEGIPHONE_SIMUNPLUG) { $script:SimUnplug = $env:MEGIPHONE_SIMUNPLUG }
  if ($env:MEGIPHONE_SIMTRUNC) { $script:SimTrunc = $env:MEGIPHONE_SIMTRUNC }
  if ($env:MEGIPHONE_SIMCONVERT) { $script:SimConvert = $env:MEGIPHONE_SIMCONVERT }
  Remove-Item -LiteralPath (Join-Path ([IO.Path]::GetTempPath()) 'megiphone-sim-unplug') -Force -ErrorAction SilentlyContinue

  # profile: load saved settings unless explicitly overridden on the command line
  $prof = $null
  if ($Profile -ne '') {
    $all = Read-Profiles
    if ($all -and ($all.PSObject.Properties.Name -contains $Profile)) { $prof = $all.$Profile; Say "Profile '$Profile' loaded." }
    else { Say "Profile '$Profile' is new." }
  }
  if ($prof) {
    if (-not $PSBoundParameters.ContainsKey('Destination') -and $prof.destination) { $Destination = $prof.destination }
    if (-not $PSBoundParameters.ContainsKey('NoPhotos') -and $null -ne $prof.photos) { $NoPhotos = -not [bool]$prof.photos }
    if (-not $PSBoundParameters.ContainsKey('NoVideos') -and $null -ne $prof.videos) { $NoVideos = -not [bool]$prof.videos }
    if (-not $PSBoundParameters.ContainsKey('NoAAE') -and $null -ne $prof.aae) { $NoAAE = -not [bool]$prof.aae }
    if (-not $PSBoundParameters.ContainsKey('NoVerify') -and $null -ne $prof.verify) { $NoVerify = -not [bool]$prof.verify }
    if (-not $PSBoundParameters.ContainsKey('IncludeFolders') -and $prof.folders) { $IncludeFolders = ($prof.folders -join ',') }
  }

  if ($Schedule -ne '') {
    $d = $Destination; if ($d -eq '' -and $prof -and $prof.destination) { $d = $prof.destination }
    if ($d -eq '' -and $Schedule -ne 'off') { Write-Error 'Use -Destination <folder> (or a profile with one) for scheduling.'; exit 2 }
    $sr = Set-BackupSchedule $Schedule $d
    if (-not $sr.ok) { Write-Host $sr.msg; exit 1 }
    if ($sr.action -eq 'dry-run') { Write-Host ("Not on Windows. Would run: " + $sr.command) }
    elseif ($sr.action -eq 'removed') { Write-Host 'Scheduled backup removed.' }
    else { Write-Host "Daily backup scheduled at $($sr.time) (Task Scheduler: 'megiphone-backup daily')." }
    exit 0
  }

  if ($Restore -ne '') {
    if (-not (Test-Path -LiteralPath $Restore)) { Write-Error "Not found: $Restore"; exit 2 }
    Say "Copying '$Restore' back onto the iPhone (experimental)..."
    Set-StayAwake $true
    try {
      $rr = Invoke-Restore $Restore { param($m) Say $m }
    } finally { Set-StayAwake $false }
    if (-not $rr.ok) { Write-Host $rr.msg; exit 1 }
    $conf = if ($rr.confirmed) { 'confirmed on the phone' } else { 'finished, but could not confirm every file on the phone' }
    Write-Host "Copied $($rr.count) file(s) to $($rr.where) ($conf). Check the iPhone Photos/Files app."
    exit 0
  }

  if ($Destination -eq '') { Write-Error 'Use -Destination <folder>'; exit 2 }
  $folders = @(); if ($IncludeFolders -ne '') { $folders = @($IncludeFolders -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
  Set-StayAwake $true
  try {
    $r = Invoke-Backup $Destination (-not $NoPhotos) (-not $NoVideos) (-not $NoAAE) (-not $NoVerify) $(if($folders.Count){$folders}else{$null}) { param($i,$n,$s,$name,$st,$eta) Write-Host ("  {0}/{1} {2} {3}   (~{4} {5})" -f $i,$n,$st,$name,(Format-Eta $eta),(L 'left')); if ($env:MEGIPHONE_SIMSTOPAFTER -and $i -ge [int]$env:MEGIPHONE_SIMSTOPAFTER) { $script:Stop = $true } }
  } finally { Set-StayAwake $false }
  if (-not $r.ok) { Write-Host $r.msg; exit 1 }
  Write-Host $r.report
  if ($Profile -ne '') {
    Save-Profile $Profile ([ordered]@{ destination=$Destination; photos=(-not $NoPhotos); videos=(-not $NoVideos); aae=(-not $NoAAE); verify=(-not $NoVerify); folders=$folders; lang=$script:Lang })
    Say "Profile '$Profile' saved."
  }
  if ($r.stats.failed -gt 0) { exit 3 } else { exit 0 }
}

# ---------- GUI (separate file, loaded only when interactive) ----------
if ($Web) { . (Join-Path $PSScriptRoot "megiphone-web.ps1") } else { . (Join-Path $PSScriptRoot "megiphone-gui.ps1") }
