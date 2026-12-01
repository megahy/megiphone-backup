Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:ThemeDark = $true
# Brand palette (Marwan's pick, v2): 0A3033 deep teal, 072123 darker teal, 1DE8B1 mint,
# CCFFE3 pale mint, F6FCFF near-white.
# Cards on the dark theme are a slightly lifted blend of the two teals so they stand apart from the
# background; the Failed counter keeps a red tint (off-palette) so errors stay visible.
$script:Pal = @{
  dark = @{
    bgTop=[System.Drawing.Color]::FromArgb(10,48,51);   bgBot=[System.Drawing.Color]::FromArgb(7,33,35)    # 0A3033 -> 072123
    card=[System.Drawing.Color]::FromArgb(15,61,66);    inner=[System.Drawing.Color]::FromArgb(7,33,35)    # card: lifted teal blend; inner: 072123
    text=[System.Drawing.Color]::FromArgb(246,252,255); sub=[System.Drawing.Color]::FromArgb(204,255,227)  # F6FCFF / CCFFE3
    accent=[System.Drawing.Color]::FromArgb(29,232,177); accentText=[System.Drawing.Color]::FromArgb(7,33,35) # 1DE8B1 with dark text
    neutral=[System.Drawing.Color]::FromArgb(7,33,35);  neutralText=[System.Drawing.Color]::FromArgb(204,255,227)
    field=[System.Drawing.Color]::FromArgb(7,33,35)
    cOK=[System.Drawing.Color]::FromArgb(29,232,177);   cUn=[System.Drawing.Color]::FromArgb(204,255,227)  # mint / pale mint
    cFail=[System.Drawing.Color]::FromArgb(255,107,94)                                                      # off-palette red for legibility
  }
  light = @{
    bgTop=[System.Drawing.Color]::FromArgb(246,252,255); bgBot=[System.Drawing.Color]::FromArgb(204,255,227) # F6FCFF -> CCFFE3
    card=[System.Drawing.Color]::FromArgb(255,255,255);  inner=[System.Drawing.Color]::FromArgb(246,252,255)
    text=[System.Drawing.Color]::FromArgb(7,33,35);      sub=[System.Drawing.Color]::FromArgb(10,48,51)     # 072123 / 0A3033
    accent=[System.Drawing.Color]::FromArgb(29,232,177); accentText=[System.Drawing.Color]::FromArgb(7,33,35)
    neutral=[System.Drawing.Color]::FromArgb(204,255,227); neutralText=[System.Drawing.Color]::FromArgb(7,33,35)
    field=[System.Drawing.Color]::FromArgb(255,255,255)
    cOK=[System.Drawing.Color]::FromArgb(11,122,92);     cUn=[System.Drawing.Color]::FromArgb(10,48,51)     # mint deepened for white bg
    cFail=[System.Drawing.Color]::FromArgb(198,47,37)                                                       # off-palette red
  }
}
function C($k){ $script:Pal[$(if($script:ThemeDark){'dark'}else{'light'})][$k] }

function Set-Round($c,$rad){
  try {
    $d2 = $rad * 2
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $gp.AddArc(0,0,$d2,$d2,180,90); $gp.AddArc($c.Width-$d2,0,$d2,$d2,270,90)
    $gp.AddArc($c.Width-$d2,$c.Height-$d2,$d2,$d2,0,90); $gp.AddArc(0,$c.Height-$d2,$d2,$d2,90,90)
    $gp.CloseFigure()
    $c.Region = New-Object System.Drawing.Region($gp)
    $gp.Dispose()
  } catch {}
}
function Round-Path($rect,$rad){
  $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d2 = $rad * 2
  if ($rect.Width -lt $d2 -or $rect.Height -lt $d2) { $gp.AddRectangle($rect); return $gp }
  $gp.AddArc($rect.X,$rect.Y,$d2,$d2,180,90); $gp.AddArc($rect.Right-$d2,$rect.Y,$d2,$d2,270,90)
  $gp.AddArc($rect.Right-$d2,$rect.Bottom-$d2,$d2,$d2,0,90); $gp.AddArc($rect.X,$rect.Bottom-$d2,$d2,$d2,90,90)
  $gp.CloseFigure()
  return $gp
}
# Small drawn icons (no emoji fonts needed): play, pause, stop, folder, check, sun, globe, up, down, clock, clockx
function New-Icon($kind,$col){
  $bmp = New-Object System.Drawing.Bitmap(20,20)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $br = New-Object System.Drawing.SolidBrush($col)
  $pen = New-Object System.Drawing.Pen($col,2)
  switch ($kind) {
    'play'  { $g.FillPolygon($br, [System.Drawing.Point[]]@([System.Drawing.Point]::new(7,4),[System.Drawing.Point]::new(7,16),[System.Drawing.Point]::new(16,10))) }
    'pause' { $g.FillRectangle($br,5,4,4,12); $g.FillRectangle($br,11,4,4,12) }
    'stop'  { $g.FillRectangle($br,5,5,10,10) }
    'folder'{ $g.FillRectangle($br,3,7,14,9); $g.FillRectangle($br,3,4,7,4) }
    'check' { $g.DrawLine($pen,4,11,8,15); $g.DrawLine($pen,8,15,16,5) }
    'sun'   { $g.DrawEllipse($pen,6,6,8,8); foreach ($a in 0,45,90,135,180,225,270,315) { $r=$a*[math]::PI/180; $g.DrawLine($pen, 10+5*[math]::Cos($r), 10+5*[math]::Sin($r), 10+8*[math]::Cos($r), 10+8*[math]::Sin($r)) } }
    'globe' { $g.DrawEllipse($pen,3,3,14,14); $g.DrawLine($pen,3,10,17,10); $g.DrawEllipse($pen,7,3,6,14) }
    'up'    { $g.DrawLine($pen,10,15,10,4); $g.DrawLine($pen,10,4,5,9); $g.DrawLine($pen,10,4,15,9); $g.DrawLine($pen,4,18,16,18) }
    'down'  { $g.DrawLine($pen,10,3,10,14); $g.DrawLine($pen,10,14,5,9); $g.DrawLine($pen,10,14,15,9); $g.DrawLine($pen,4,18,16,18) }
    'clock' { $g.DrawEllipse($pen,3,3,14,14); $g.DrawLine($pen,10,6,10,11); $g.DrawLine($pen,10,11,14,11) }
    'clockx'{ $g.DrawEllipse($pen,3,3,14,14); $g.DrawLine($pen,10,6,10,11); $g.DrawLine($pen,2,18,18,2) }
  }
  $g.Dispose(); $br.Dispose(); $pen.Dispose()
  return $bmp
}
function Set-BtnIcon($b,$kind,$col){
  try {
    if ($b.Image) { $b.Image.Dispose() }
    $b.Image = New-Icon $kind $col
    $b.ImageAlign = 'MiddleLeft'; $b.TextAlign = 'MiddleCenter'
    $b.TextImageRelation = 'ImageBeforeText'
    $b.Padding = New-Object System.Windows.Forms.Padding(10,0,0,0)
  } catch {}
}
function New-Card($x,$y,$w,$h){
  $p = New-Object System.Windows.Forms.Panel
  $p.Location = "$x,$y"; $p.Size = "$w,$h"
  Set-Round $p 12
  return $p
}
function New-FlatBtn($x,$y,$w,$h){
  $b = New-Object System.Windows.Forms.Button
  $b.Location = "$x,$y"; $b.Size = "$w,$h"
  $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
  $b.Font = New-Object System.Drawing.Font('Segoe UI',9.5,[System.Drawing.FontStyle]::Bold)
  Set-Round $b 8
  return $b
}

$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(820,800); $form.StartPosition='CenterScreen'
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font('Segoe UI',9.5)
$form.Add_Paint({
  param($s,$e)
  try {
    $r = $s.ClientRectangle
    if ($r.Width -gt 0 -and $r.Height -gt 0) {
      $br = New-Object System.Drawing.Drawing2D.LinearGradientBrush($r, (C 'bgTop'), (C 'bgBot'), 90.0)
      $e.Graphics.FillRectangle($br, $r); $br.Dispose()
    }
  } catch {}
})

# ---- header ----
$lblTitle = New-Object System.Windows.Forms.Label; $lblTitle.Location='24,16'; $lblTitle.AutoSize=$true
$lblTitle.Font = New-Object System.Drawing.Font('Segoe UI',20,[System.Drawing.FontStyle]::Bold)
$lblSub = New-Object System.Windows.Forms.Label; $lblSub.Location='26,56'; $lblSub.AutoSize=$true
$lblSub.Font = New-Object System.Drawing.Font('Segoe UI',9.5)
$btnTheme = New-FlatBtn 588 22 90 30
$btnLang  = New-FlatBtn 688 22 108 30

# ---- card 1: destination + profile ----
$card1 = New-Card 24 92 772 96
$lblDest = New-Object System.Windows.Forms.Label; $lblDest.Location='12,10'; $lblDest.AutoSize=$true
$txtDest = New-Object System.Windows.Forms.TextBox; $txtDest.Location='12,34'; $txtDest.Size='440,30'
$txtDest.BorderStyle='FixedSingle'; $txtDest.Font = New-Object System.Drawing.Font('Segoe UI',10)
$txtDest.Text = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'iPhone-backup'
$btnBrowse = New-FlatBtn 462 34 90 30
$lblProf = New-Object System.Windows.Forms.Label; $lblProf.Location='570,10'; $lblProf.AutoSize=$true
$cmbProfile = New-Object System.Windows.Forms.ComboBox; $cmbProfile.Location='570,34'; $cmbProfile.Size='120,30'
$cmbProfile.FlatStyle='Flat'; $cmbProfile.Font = New-Object System.Drawing.Font('Segoe UI',10)
$btnSaveProf = New-FlatBtn 700 34 60 30
$card1.Controls.AddRange(@($lblDest,$txtDest,$btnBrowse,$lblProf,$cmbProfile,$btnSaveProf))

# ---- card 2: what to copy ----
$card2 = New-Card 24 200 772 84
$cbP = New-Object System.Windows.Forms.CheckBox; $cbP.Location='14,12';  $cbP.Checked=$true; $cbP.AutoSize=$true
$cbV = New-Object System.Windows.Forms.CheckBox; $cbV.Location='140,12'; $cbV.Checked=$true; $cbV.AutoSize=$true
$cbA = New-Object System.Windows.Forms.CheckBox; $cbA.Location='266,12'; $cbA.Checked=$true; $cbA.AutoSize=$true
$cbH = New-Object System.Windows.Forms.CheckBox; $cbH.Location='466,12'; $cbH.Checked=$true; $cbH.AutoSize=$true
$btnFolders = New-FlatBtn 12 44 110 28
$lblFolders = New-Object System.Windows.Forms.Label; $lblFolders.Location='132,49'; $lblFolders.AutoSize=$true
$card2.Controls.AddRange(@($cbP,$cbV,$cbA,$cbH,$btnFolders,$lblFolders))

# ---- card 3: actions ----
$card3 = New-Card 24 296 772 104
$btnStart = New-FlatBtn 12 12 170 38
$btnPause = New-FlatBtn 192 12 110 38; $btnPause.Enabled=$false
$btnStop  = New-FlatBtn 312 12 110 38; $btnStop.Enabled=$false
$btnOpen  = New-FlatBtn 432 12 140 38; $btnOpen.Enabled=$false
$btnRestore  = New-FlatBtn 12  58 220 34
$btnSchedule = New-FlatBtn 242 58 130 34
$btnUnsched  = New-FlatBtn 382 58 130 34
$btnApple    = New-FlatBtn 522 58 238 34
$card3.Controls.AddRange(@($btnStart,$btnPause,$btnStop,$btnOpen,$btnRestore,$btnSchedule,$btnUnsched,$btnApple))

# ---- card 4: progress ----
$card4 = New-Card 24 412 772 118
$pbar = New-Object System.Windows.Forms.Panel; $pbar.Location='12,14'; $pbar.Size='748,24'
$script:Pct = 0
$pbar.Add_Paint({
  param($s,$e)
  try {
    $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'
    $rect = $s.ClientRectangle
    if ($rect.Width -le 0 -or $rect.Height -le 0) { return }
    $path = Round-Path $rect 12
    $br = New-Object System.Drawing.SolidBrush((C 'inner')); $g.FillPath($br, $path); $br.Dispose(); $path.Dispose()
    $fw = 0
    if ($script:Pct -gt 0) {
      $fw = [int]($rect.Width * $script:Pct / 100.0); if ($fw -lt 24) { $fw = 24 }
      $fr = New-Object System.Drawing.Rectangle(0,0,$fw,$rect.Height)
      $fp = Round-Path $fr 12
      $fb = New-Object System.Drawing.SolidBrush((C 'accent')); $g.FillPath($fb, $fp); $fb.Dispose(); $fp.Dispose()
    }
    $txt = "$($script:Pct)%"
    $f = New-Object System.Drawing.Font('Segoe UI',9.5,[System.Drawing.FontStyle]::Bold)
    $sz = $g.MeasureString($txt,$f)
    if ($script:Pct -ge 12) {
      $tb = New-Object System.Drawing.SolidBrush((C 'accentText'))
      $g.DrawString($txt,$f,$tb,($fw-$sz.Width)/2,($rect.Height-$sz.Height)/2)
    } else {
      $tb = New-Object System.Drawing.SolidBrush((C 'text'))
      $g.DrawString($txt,$f,$tb,[math]::Min($fw+8,$rect.Width-$sz.Width-4),($rect.Height-$sz.Height)/2)
    }
    $tb.Dispose(); $f.Dispose()
  } catch {}
})
$lblStat = New-Object System.Windows.Forms.Label; $lblStat.Location='12,40'; $lblStat.Size='748,20'; $lblStat.Text=''
$numCopied = New-Object System.Windows.Forms.Label; $numCopied.Location='12,66'; $numCopied.AutoSize=$true
$numCopied.Font = New-Object System.Drawing.Font('Segoe UI',20,[System.Drawing.FontStyle]::Bold); $numCopied.Text='0'
$capCopied = New-Object System.Windows.Forms.Label; $capCopied.Location='12,102'; $capCopied.AutoSize=$true
$numUnchanged = New-Object System.Windows.Forms.Label; $numUnchanged.Location='180,66'; $numUnchanged.AutoSize=$true
$numUnchanged.Font = New-Object System.Drawing.Font('Segoe UI',20,[System.Drawing.FontStyle]::Bold); $numUnchanged.Text='0'
$capUnchanged = New-Object System.Windows.Forms.Label; $capUnchanged.Location='180,102'; $capUnchanged.AutoSize=$true
$numFailed = New-Object System.Windows.Forms.Label; $numFailed.Location='380,66'; $numFailed.AutoSize=$true
$numFailed.Font = New-Object System.Drawing.Font('Segoe UI',20,[System.Drawing.FontStyle]::Bold); $numFailed.Text='0'
$capFailed = New-Object System.Windows.Forms.Label; $capFailed.Location='380,102'; $capFailed.AutoSize=$true
$lblMB = New-Object System.Windows.Forms.Label; $lblMB.Location='620,72'; $lblMB.AutoSize=$true
$lblMB.Font = New-Object System.Drawing.Font('Segoe UI',14,[System.Drawing.FontStyle]::Bold); $lblMB.Text='0 MB'
$card4.Height = 136
$card4.Controls.AddRange(@($pbar,$lblStat,$numCopied,$capCopied,$numUnchanged,$capUnchanged,$numFailed,$capFailed,$lblMB))

# ---- card 5: log ----
$card5 = New-Card 24 560 772 176
$txtLog = New-Object System.Windows.Forms.TextBox; $txtLog.Location='8,8'; $txtLog.Size='756,160'
$txtLog.Multiline=$true; $txtLog.ScrollBars='Vertical'; $txtLog.ReadOnly=$true; $txtLog.BorderStyle='None'
$txtLog.Font = New-Object System.Drawing.Font('Consolas',9)
$card5.Controls.Add($txtLog)

# ---- footer note ----
$lblNote = New-Object System.Windows.Forms.Label; $lblNote.Location='26,748'; $lblNote.Size='768,40'

$form.Controls.AddRange(@($lblTitle,$lblSub,$btnTheme,$btnLang,$card1,$card2,$card3,$card4,$card5,$lblNote))

$script:OnlyFolders = $null
$script:NeutralBtns = @($btnBrowse,$btnFolders,$btnSaveProf,$btnPause,$btnStop,$btnOpen,$btnLang,$btnTheme,$btnRestore,$btnSchedule,$btnUnsched,$btnApple)
$script:TextLabels  = @($lblDest,$lblProf,$lblFolders,$lblStat,$capCopied,$capUnchanged,$capFailed)

function Apply-Theme {
  $form.Invalidate()
  foreach ($cd in @($card1,$card2,$card3,$card4,$card5)) { $cd.BackColor = C 'card' }
  $lblTitle.ForeColor = C 'text'; $lblSub.ForeColor = C 'sub'; $lblNote.ForeColor = C 'sub'; $lblMB.ForeColor = C 'text'
  foreach ($lb in $script:TextLabels) { $lb.ForeColor = C 'text' }
  $lblFolders.ForeColor = C 'sub'; $lblStat.ForeColor = C 'sub'
  foreach ($cb in @($cbP,$cbV,$cbA,$cbH)) { $cb.BackColor = C 'card'; $cb.ForeColor = C 'text' }
  $txtDest.BackColor = C 'field'; $txtDest.ForeColor = C 'text'
  $cmbProfile.BackColor = C 'field'; $cmbProfile.ForeColor = C 'text'
  $txtLog.BackColor = C 'inner'
  $txtLog.ForeColor = $(if($script:ThemeDark){[System.Drawing.Color]::FromArgb(250,245,233)}else{[System.Drawing.Color]::FromArgb(57,37,37)})
  foreach ($b in $script:NeutralBtns) { $b.BackColor = C 'neutral'; $b.ForeColor = C 'neutralText' }
  $btnStart.BackColor = C 'accent'; $btnStart.ForeColor = C 'accentText'
  $pbar.Invalidate()
  $numCopied.ForeColor = C 'cOK'; $numUnchanged.ForeColor = C 'cUn'; $numFailed.ForeColor = C 'cFail'
  $nic = C 'neutralText'; $aic = C 'accentText'
  Set-BtnIcon $btnStart 'play' $aic;    Set-BtnIcon $btnPause 'pause' $nic;  Set-BtnIcon $btnStop 'stop' $nic
  Set-BtnIcon $btnOpen 'folder' $nic;   Set-BtnIcon $btnBrowse 'folder' $nic; Set-BtnIcon $btnFolders 'folder' $nic
  Set-BtnIcon $btnSaveProf 'check' $nic; Set-BtnIcon $btnTheme 'sun' $nic;   Set-BtnIcon $btnLang 'globe' $nic
  Set-BtnIcon $btnRestore 'up' $nic;    Set-BtnIcon $btnSchedule 'clock' $nic; Set-BtnIcon $btnUnsched 'clockx' $nic
  Set-BtnIcon $btnApple 'down' $nic
}

function Apply-Lang {
  $form.Text = (L 'title') + ' ' + $script:Version
  $lblTitle.Text=(L 'title'); $lblSub.Text=(L 'sub'); $lblDest.Text=(L 'dest'); $btnBrowse.Text=(L 'browse')
  $cbP.Text=(L 'photos'); $cbV.Text=(L 'videos'); $cbA.Text=(L 'aae'); $cbH.Text=(L 'verify')
  $btnFolders.Text=(L 'folders')
  if (-not $script:OnlyFolders) { $lblFolders.Text=(L 'allFolders') } else { $lblFolders.Text=($script:OnlyFolders -join ', ') }
  $lblProf.Text=(L 'profile'); $btnSaveProf.Text=(L 'saveProfile')
  $btnStart.Text=(L 'start'); $btnPause.Text= if($script:Paused){L 'resume'}else{L 'pause'}; $btnStop.Text=(L 'stop'); $btnOpen.Text=(L 'open'); $btnLang.Text=(L 'lang')
  $btnTheme.Text = $(if($script:ThemeDark){if($script:Lang -eq 'ar'){'فاتح'}else{'Light'}}else{if($script:Lang -eq 'ar'){'داكن'}else{'Dark'}})
  $btnRestore.Text=(L 'restoreBtn'); $btnSchedule.Text=(L 'schedule'); $btnUnsched.Text=(L 'unschedule'); $btnApple.Text=(L 'installApple')
  $capCopied.Text=(L 'ok'); $capUnchanged.Text=(L 'unchanged'); $capFailed.Text=(L 'failed')
  $lblNote.Text=(L 'note')
  $rtl = ($script:Lang -eq 'ar'); $form.RightToLeft = $(if($rtl){'Yes'}else{'No'}); $form.RightToLeftLayout = $rtl
}

function Update-ProfileList {
  $cmbProfile.Items.Clear()
  $all = Read-Profiles
  if ($all) { foreach ($n in $all.PSObject.Properties.Name) { [void]$cmbProfile.Items.Add($n) } }
}
$script:Log = { param($m) $txtLog.AppendText($m + "`r`n"); [System.Windows.Forms.Application]::DoEvents() }

$btnBrowse.Add_Click({ $d = New-Object System.Windows.Forms.FolderBrowserDialog; if ($d.ShowDialog() -eq 'OK') { $txtDest.Text = $d.SelectedPath } })
$btnLang.Add_Click({ $script:Lang = $(if($script:Lang -eq 'en'){'ar'}else{'en'}); Apply-Lang })
$btnTheme.Add_Click({ $script:ThemeDark = -not $script:ThemeDark; Apply-Theme; Apply-Lang })
$btnPause.Add_Click({ $script:Paused = -not $script:Paused; Apply-Lang })
$btnStop.Add_Click({ $script:Stop = $true })
$script:LastBase = ''
$btnOpen.Add_Click({ if ($script:LastBase) { Start-Process explorer.exe $script:LastBase } })
$btnApple.Add_Click({ Start-Process 'https://apps.microsoft.com/detail/9np83lwlpz9k' })
$btnFolders.Add_Click({
  $dev = Get-DeviceRoot
  if ($null -eq $dev -or $null -eq $dev.Node) { [System.Windows.Forms.MessageBox]::Show((L 'nodev'),'megiphone-backup') | Out-Null; return }
  $names = Get-DcimFolders $dev
  if ($names.Count -eq 0) { [System.Windows.Forms.MessageBox]::Show((L 'empty'),'megiphone-backup') | Out-Null; return }
  $dlg = New-Object System.Windows.Forms.Form; $dlg.Size='340,360'; $dlg.StartPosition='CenterParent'; $dlg.Text=(L 'folders')
  $clb = New-Object System.Windows.Forms.CheckedListBox; $clb.Location='12,40'; $clb.Size='300,240'; $clb.CheckOnClick=$true
  foreach ($n in $names) { [void]$clb.Items.Add($n, $(if(-not $script:OnlyFolders -or ($script:OnlyFolders -contains $n)){$true}else{$false})) }
  $lab = New-Object System.Windows.Forms.Label; $lab.Location='12,12'; $lab.AutoSize=$true; $lab.Text=(L 'pickFolders')
  $okb = New-Object System.Windows.Forms.Button; $okb.Location='12,288'; $okb.Size='140,30'; $okb.Text='OK'; $okb.DialogResult='OK'
  $dlg.Controls.AddRange(@($lab,$clb,$okb)); $dlg.AcceptButton=$okb
  if ($dlg.ShowDialog() -eq 'OK') {
    $sel = @($clb.CheckedItems | ForEach-Object { [string]$_ })
    if ($sel.Count -eq 0 -or $sel.Count -eq $names.Count) { $script:OnlyFolders = $null } else { $script:OnlyFolders = $sel }
    Apply-Lang
  }
})
$btnSaveProf.Add_Click({
  $name = $cmbProfile.Text.Trim()
  if ($name -eq '') { return }
  Save-Profile $name ([ordered]@{ destination=$txtDest.Text; photos=$cbP.Checked; videos=$cbV.Checked; aae=$cbA.Checked; verify=$cbH.Checked; folders=$(if($script:OnlyFolders){$script:OnlyFolders}else{@()}); lang=$script:Lang; dark=$script:ThemeDark })
  Update-ProfileList; $cmbProfile.Text = $name
})
$cmbProfile.Add_SelectedIndexChanged({
  $all = Read-Profiles; $name = $cmbProfile.Text
  if ($all -and ($all.PSObject.Properties.Name -contains $name)) {
    $p = $all.$name
    if ($p.destination) { $txtDest.Text = $p.destination }
    if ($null -ne $p.photos) { $cbP.Checked = [bool]$p.photos }
    if ($null -ne $p.videos) { $cbV.Checked = [bool]$p.videos }
    if ($null -ne $p.aae) { $cbA.Checked = [bool]$p.aae }
    if ($null -ne $p.verify) { $cbH.Checked = [bool]$p.verify }
    if ($null -ne $p.dark) { $script:ThemeDark = [bool]$p.dark; Apply-Theme }
    if ($p.folders -and $p.folders.Count -gt 0) { $script:OnlyFolders = @($p.folders) } else { $script:OnlyFolders = $null }
    if ($p.lang) { $script:Lang = $p.lang }
    Apply-Lang
  }
})
$btnSchedule.Add_Click({
  $r = Set-BackupSchedule '21:00' $txtDest.Text
  if ($r.ok) { [System.Windows.Forms.MessageBox]::Show((L 'scheduledOk'),'megiphone-backup') | Out-Null }
  else { [System.Windows.Forms.MessageBox]::Show($r.msg,'megiphone-backup') | Out-Null }
})
$btnUnsched.Add_Click({ Set-BackupSchedule 'off' '' | Out-Null; [System.Windows.Forms.MessageBox]::Show((L 'scheduledOff'),'megiphone-backup') | Out-Null })
$btnRestore.Add_Click({
  $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = (L 'restorePick')
  if ($d.ShowDialog() -ne 'OK') { return }
  $btnRestore.Enabled=$false; Say (L 'restorePick')
  Set-StayAwake $true
  try {
    $rr = Invoke-Restore $d.SelectedPath { param($m) Say $m }
    if ($rr.ok) { [System.Windows.Forms.MessageBox]::Show((L 'restoreDone'),'megiphone-backup') | Out-Null }
    else { [System.Windows.Forms.MessageBox]::Show($rr.msg,'megiphone-backup') | Out-Null }
  } catch { [System.Windows.Forms.MessageBox]::Show($_.Exception.Message,'megiphone-backup') | Out-Null }
  finally { Set-StayAwake $false; $btnRestore.Enabled=$true }
})
$btnStart.Add_Click({
  $script:Stop=$false; $script:Paused=$false; Apply-Lang
  $btnStart.Enabled=$false; $btnPause.Enabled=$true; $btnStop.Enabled=$true; $txtLog.Clear(); $script:Pct=0; $pbar.Invalidate()
  $prog = { param($i,$n,$s,$name,$st,$eta)
    $pct = 0; if ($n -gt 0) { $pct = [int](100*$i/$n) }
    $script:Pct = $pct; $pbar.Invalidate()
    $lblStat.Text = "$i / $n   $name   ~$(Format-Eta $eta) $(L 'left')"
    $numCopied.Text = "$($s.ok)"; $numUnchanged.Text = "$($s.skipped)"; $numFailed.Text = "$($s.failed)"
    $lblMB.Text = "$([math]::Round($s.bytes/1MB,1)) MB"
    [System.Windows.Forms.Application]::DoEvents() }
  Set-StayAwake $true
  try {
    $r = Invoke-Backup $txtDest.Text $cbP.Checked $cbV.Checked $cbA.Checked $cbH.Checked $script:OnlyFolders $prog
    if (-not $r.ok) { [System.Windows.Forms.MessageBox]::Show($r.msg,'megiphone-backup') | Out-Null }
    else { $script:LastBase=$r.base; $btnOpen.Enabled=$true; Say 'Done. REPORT.txt and report.json saved in the backup folder.'; $txtLog.AppendText($r.report + "`r`n") }
  } catch { [System.Windows.Forms.MessageBox]::Show($_.Exception.Message,'megiphone-backup') | Out-Null }
  finally { Set-StayAwake $false }
  $btnStart.Enabled=$true; $btnPause.Enabled=$false; $btnStop.Enabled=$false
})

Update-ProfileList
Apply-Theme
Apply-Lang
[void]$form.ShowDialog()
