# megiphone-backup local web interface. Loaded by megiphone-backup.ps1 when started with -Web.
# Listens on 127.0.0.1 only. Every request needs a random per-run token and a localhost Host header.
$script:WebMode = $true
$script:WebLog = New-Object System.Collections.ArrayList
$script:Running = $false
$script:Job = $null
$script:Quit = $false
$script:Msg = ''
$script:LastReport = ''
$script:LastBase = ''
$script:Prog = @{ pct=0; i=0; n=0; name=''; eta=''; ok=0; skipped=0; failed=0; mb=0 }
$script:WebToken = ([guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N'))
$script:LastPoll = Get-Date
$script:Polled = $false
$script:Log = { param($m) [void]$script:WebLog.Add([string]$m); if ($script:WebLog.Count -gt 2000) { $script:WebLog.RemoveRange(0,500) } }

$script:WebHtml = @'
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>megiphone-backup</title>
<style>
:root{--bg1:#0b1220;--bg2:#18243d;--card:#1a243a;--inner:#0f172a;--text:#f1f5f9;--sub:#94a3b8;--acc:#3b82f6;--acct:#fff;--neu:#334155;--neut:#e2e8f0;--ok:#22c55e;--un:#38bdf8;--bad:#ef4444;--line:#2b3a57}
[data-theme=light]{--bg1:#eef2f7;--bg2:#dbe4f0;--card:#fff;--inner:#f8fafc;--text:#0f172a;--sub:#64748b;--acc:#2563eb;--neu:#e2e8f0;--neut:#1e293b;--ok:#16a34a;--un:#0284c7;--bad:#dc2626;--line:#d5deea}
*{box-sizing:border-box}
body{margin:0;min-height:100vh;font:15px "Segoe UI",system-ui,sans-serif;color:var(--text);background:linear-gradient(180deg,var(--bg1),var(--bg2)) fixed}
.wrap{max-width:980px;margin:0 auto;padding:22px 20px 40px}
header{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin-bottom:16px}
h1{margin:0;font-size:28px}.subt{color:var(--sub);margin-top:4px}
.card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:16px;margin-bottom:14px}
label.l{display:block;color:var(--sub);font-size:13px;margin-bottom:6px}
.row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
input[type=text],select{background:var(--inner);color:var(--text);border:1px solid var(--line);border-radius:8px;padding:9px 11px;font:inherit}
input[type=text].grow{flex:1;min-width:220px}
button{display:inline-flex;align-items:center;gap:8px;border:0;border-radius:9px;padding:10px 14px;font:inherit;font-weight:600;background:var(--neu);color:var(--neut);cursor:pointer}
button:hover:not(:disabled){filter:brightness(1.12)}button:disabled{opacity:.45;cursor:default}
button.pri{background:var(--acc);color:var(--acct)}
svg{width:18px;height:18px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}svg .f{fill:currentColor;stroke:none}
.chk{display:flex;align-items:center;gap:7px;margin-inline-end:14px}
.chk input{width:17px;height:17px;accent-color:var(--acc)}
.bar{position:relative;height:26px;background:var(--inner);border-radius:13px;overflow:hidden}
.fill{height:100%;width:0;min-width:0;background:var(--acc);border-radius:13px;transition:width .4s}
.pct{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-weight:700;font-size:13px;color:var(--text)}
.pct.hi{color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.45)}
.stats{display:flex;gap:34px;flex-wrap:wrap;margin-top:12px;align-items:flex-end}
.stat b{display:block;font-size:30px;line-height:1.1}.stat span{color:var(--sub);font-size:13px}
.mb{margin-inline-start:auto;font-size:19px;font-weight:700}
#eta{color:var(--sub);margin-top:10px}
#log{background:var(--inner);border-radius:10px;padding:12px;height:260px;overflow:auto;font:12.5px Consolas,monospace;white-space:pre-wrap;color:var(--neut)}
.note{color:var(--sub);font-size:13px;margin-top:6px}
#banner{display:none;background:#7f1d1d;color:#fff;border-radius:10px;padding:11px 14px;margin-bottom:14px}
#folders{display:none;margin-top:12px;padding-top:12px;border-top:1px solid var(--line)}
[dir=rtl] .pct{direction:ltr}
#log,#dest,#eta{direction:ltr;text-align:start}
[dir=rtl] #log,[dir=rtl] #eta{text-align:left}
</style></head>
<body data-theme="dark"><div class="wrap">
<header>
 <div><h1>megiphone-backup</h1><div class="subt" id="t_sub"></div></div>
 <div class="row">
  <button id="bTheme"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1"/></svg><span id="t_theme"></span></button>
  <button id="bLang"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/></svg><span id="t_lang"></span></button>
  <button id="bQuit"><svg viewBox="0 0 24 24"><path d="M12 3v9M6.5 6.5a8 8 0 1 0 11 0"/></svg><span id="t_quit"></span></button>
 </div>
</header>
<div id="banner"></div>
<div class="card">
 <label class="l" id="t_dest"></label>
 <div class="row">
  <input type="text" id="dest" class="grow">
  <button id="bBrowse"><svg viewBox="0 0 24 24"><path d="M3 7h6l2 2h10v10H3z"/></svg><span id="t_browse"></span></button>
 </div>
 <div class="row" style="margin-top:12px">
  <label class="l" style="margin:0" id="t_profile"></label>
  <input type="text" id="prof" list="proflist" style="width:170px"><datalist id="proflist"></datalist>
  <button id="bSaveProf"><svg viewBox="0 0 24 24"><path d="M4 12l5 5L20 6"/></svg><span id="t_saveprof"></span></button>
 </div>
</div>
<div class="card">
 <div class="row">
  <label class="chk"><input type="checkbox" id="cP" checked><span id="t_photos"></span></label>
  <label class="chk"><input type="checkbox" id="cV" checked><span id="t_videos"></span></label>
  <label class="chk"><input type="checkbox" id="cA" checked><span id="t_aae"></span></label>
  <label class="chk"><input type="checkbox" id="cH" checked><span id="t_verify"></span></label>
 </div>
 <div class="row" style="margin-top:12px">
  <button id="bFolders"><svg viewBox="0 0 24 24"><path d="M3 7h6l2 2h10v10H3z"/></svg><span id="t_folders"></span></button>
  <span class="note" id="foldersLbl" style="margin:0"></span>
 </div>
 <div id="folders"></div>
</div>
<div class="card">
 <div class="row">
  <button class="pri" id="bStart"><svg viewBox="0 0 24 24"><path class="f" d="M7 4l13 8-13 8z"/></svg><span id="t_start"></span></button>
  <button id="bPause" disabled><svg viewBox="0 0 24 24"><path class="f" d="M6 4h4v16H6zM14 4h4v16h-4z"/></svg><span id="t_pause"></span></button>
  <button id="bStop" disabled><svg viewBox="0 0 24 24"><path class="f" d="M5 5h14v14H5z"/></svg><span id="t_stop"></span></button>
  <button id="bOpen" disabled><svg viewBox="0 0 24 24"><path d="M3 7h6l2 2h10v10H3z"/></svg><span id="t_open"></span></button>
 </div>
 <div class="row" style="margin-top:10px">
  <button id="bRestore"><svg viewBox="0 0 24 24"><path d="M12 19V5M6 11l6-6 6 6M5 21h14"/></svg><span id="t_restore"></span></button>
  <button id="bSched"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg><span id="t_sched"></span></button>
  <button id="bUnsched"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2M4 20L20 4"/></svg><span id="t_unsched"></span></button>
  <button id="bApple"><svg viewBox="0 0 24 24"><path d="M12 4v11M7 10l5 5 5-5M5 20h14"/></svg><span id="t_apple"></span></button>
 </div>
</div>
<div class="card">
 <div class="bar"><div class="fill" id="fill"></div><div class="pct" id="pct">0%</div></div>
 <div id="eta"></div>
 <div class="stats">
  <div class="stat"><b id="nOk" style="color:var(--ok)">0</b><span id="t_ok"></span></div>
  <div class="stat"><b id="nUn" style="color:var(--un)">0</b><span id="t_un"></span></div>
  <div class="stat"><b id="nBad" style="color:var(--bad)">0</b><span id="t_bad"></span></div>
  <div class="mb" id="mb">0 MB</div>
 </div>
</div>
<div class="card"><div id="log"></div></div>
<div class="note" id="t_note"></div>
<div class="note">megiphone-backup <span id="ver"></span> &middot; 127.0.0.1 only</div>
</div>
<script>
const TOKEN="__TOKEN__";
const I={en:{sub:"Copy iPhone photos and videos to this PC",theme_l:"Light",theme_d:"Dark",lang:"العربية",quit:"Quit",dest:"Save to",browse:"Browse...",profile:"Profile",saveprof:"Save",photos:"Photos",videos:"Videos",aae:"Edit files (.AAE)",verify:"Record SHA-256 hashes",folders:"Folders...",allf:"All camera folders",start:"Start backup",pause:"Pause",resume:"Resume",stop:"Stop",open:"Open folder",restore:"Copy back to iPhone (experimental)",sched:"Daily 9 pm",unsched:"No schedule",apple:"Get Apple Devices app",ok:"Copied",un:"Unchanged",bad:"Failed",left:"left",calc:"calculating",note:"Only photos and videos can be copied. Not SMS, contacts, apps, or app data. Use Apple Devices/iTunes backup for those.",bye:"megiphone-backup has stopped. You can close this tab.",quitq:"Stop megiphone-backup?",pickf:"Choose which camera folders to copy:",schedok:"Daily backup at 9 pm scheduled.",schedoff:"Scheduled backup removed.",restok:"Copy-back finished. Check the iPhone. Experimental: not every iPhone accepts files from a PC.",lost:"Lost connection to the tool. Is it still running?"},
ar:{sub:"انسخ صور وفيديوهات الآيفون إلى هذا الكمبيوتر",theme_l:"فاتح",theme_d:"داكن",lang:"English",quit:"إنهاء",dest:"مكان الحفظ",browse:"استعراض...",profile:"ملف الإعدادات",saveprof:"حفظ",photos:"الصور",videos:"الفيديوهات",aae:"ملفات التعديل (.AAE)",verify:"سجّل بصمة SHA-256",folders:"المجلدات...",allf:"كل مجلدات الكاميرا",start:"ابدأ النسخ",pause:"إيقاف مؤقت",resume:"استئناف",stop:"إيقاف",open:"فتح المجلد",restore:"نسخ إلى الآيفون (تجريبي)",sched:"يوميًا 9 مساءً",unsched:"بدون جدولة",apple:"تثبيت Apple Devices",ok:"تم النسخ",un:"بدون تغيير",bad:"فشل",left:"متبقٍ",calc:"جارٍ الحساب",note:"يمكن نسخ الصور والفيديوهات فقط. لا يمكن نسخ الرسائل أو جهات الاتصال أو التطبيقات. استخدم نسخة Apple Devices/iTunes لهذه.",bye:"توقف البرنامج. يمكنك إغلاق هذه الصفحة.",quitq:"إيقاف البرنامج؟",pickf:"اختر مجلدات الكاميرا التي تريد نسخها:",schedok:"تمت جدولة نسخة يومية الساعة 9 مساءً.",schedoff:"تمت إزالة النسخة المجدولة.",restok:"انتهى النسخ إلى الآيفون. افحص الهاتف. تجريبي: ليس كل آيفون يقبل ملفات من الكمبيوتر.",lost:"انقطع الاتصال بالبرنامج. هل ما زال يعمل؟"}};
const QP=new URLSearchParams(location.search);
let lang=QP.get('lang')||localStorage.getItem('mlang')||'en', theme=QP.get('theme')||localStorage.getItem('mtheme')||'dark', only=null, folderNames=[], last={};
const $=id=>document.getElementById(id);
const t=k=>I[lang][k];
async function api(p,b){const r=await fetch(p,{method:b===undefined?'GET':'POST',headers:{'X-Token':TOKEN,'Content-Type':'application/json'},body:b===undefined?undefined:JSON.stringify(b)});return r.json();}
function applyTexts(){
 document.documentElement.lang=lang;document.documentElement.dir=lang==='ar'?'rtl':'ltr';document.body.dataset.theme=theme;
 const m={t_sub:'sub',t_lang:'lang',t_quit:'quit',t_dest:'dest',t_browse:'browse',t_profile:'profile',t_saveprof:'saveprof',t_photos:'photos',t_videos:'videos',t_aae:'aae',t_verify:'verify',t_folders:'folders',t_start:'start',t_stop:'stop',t_open:'open',t_restore:'restore',t_sched:'sched',t_unsched:'unsched',t_apple:'apple',t_ok:'ok',t_un:'un',t_bad:'bad',t_note:'note'};
 for(const k in m)$(k).textContent=t(m[k]);
 $('t_theme').textContent=theme==='dark'?t('theme_l'):t('theme_d');
 $('t_pause').textContent=last.paused?t('resume'):t('pause');
 $('foldersLbl').textContent=only?only.join(', '):t('allf');
}
function render(s){
 last=s;$('ver').textContent=s.version||'';
 $('fill').style.width=Math.max(s.pct>0?3:0,s.pct)+'%';$('pct').textContent=s.pct+'%';$('pct').className='pct'+(s.pct>=50?' hi':'');
 const eta=s.running?(s.eta?s.eta+' '+t('left'):t('calc')):'';
 $('eta').textContent=s.running?(s.i+' / '+s.n+'   '+s.name+'   ~'+eta):'';
 $('nOk').textContent=s.ok;$('nUn').textContent=s.skipped;$('nBad').textContent=s.failed;$('mb').textContent=s.mb+' MB';
 $('bStart').disabled=s.running;$('bPause').disabled=!s.running;$('bStop').disabled=!s.running;$('bRestore').disabled=s.running;
 $('bOpen').disabled=!s.base;
 $('t_pause').textContent=s.paused?t('resume'):t('pause');
 const lg=$('log'),stick=lg.scrollTop+lg.clientHeight>=lg.scrollHeight-30;
 lg.textContent=(s.log||[]).join('\n')+(s.report?'\n\n'+s.report:'');if(stick)lg.scrollTop=lg.scrollHeight;
 const b=$('banner');if(s.msg){b.style.display='block';b.textContent=s.msg}else b.style.display='none';
}
async function poll(){try{render(await api('/api/state'))}catch(e){const b=$('banner');b.style.display='block';b.textContent=t('lost')}}
function settings(){return{destination:$('dest').value,photos:$('cP').checked,videos:$('cV').checked,aae:$('cA').checked,verify:$('cH').checked,folders:only||[],lang:lang,dark:theme==='dark'}}
$('bTheme').onclick=()=>{theme=theme==='dark'?'light':'dark';localStorage.setItem('mtheme',theme);applyTexts()};
$('bLang').onclick=()=>{lang=lang==='en'?'ar':'en';localStorage.setItem('mlang',lang);applyTexts()};
$('bQuit').onclick=async()=>{if(confirm(t('quitq'))){try{await api('/api/quit',{})}catch(e){}document.body.innerHTML='<div style="padding:40px;font:18px sans-serif;color:#888">'+t('bye')+'</div>'}};
$('bBrowse').onclick=async()=>{const r=await api('/api/browse',{});if(r.path)$('dest').value=r.path};
$('bStart').onclick=async()=>{const r=await api('/api/start',settings());if(r.error)alert(r.error);poll()};
$('bPause').onclick=async()=>{await api('/api/pause',{});poll()};
$('bStop').onclick=async()=>{await api('/api/stop',{});poll()};
$('bOpen').onclick=()=>api('/api/open',{});
$('bApple').onclick=()=>api('/api/apple',{});
$('bSched').onclick=async()=>{const r=await api('/api/schedule',{time:'21:00',destination:$('dest').value});alert(r.ok?t('schedok'):(r.msg||'error'))};
$('bUnsched').onclick=async()=>{await api('/api/schedule',{time:'off'});alert(t('schedoff'))};
$('bRestore').onclick=async()=>{const p=await api('/api/browse',{});if(!p.path)return;const r=await api('/api/restore',{path:p.path,lang:lang});if(r.error)alert(r.error);poll()};
$('bFolders').onclick=async()=>{
 const box=$('folders');if(box.style.display==='block'){box.style.display='none';return}
 const r=await api('/api/folders?lang='+lang);if(r.error){alert(r.error);return}
 folderNames=r.folders;box.innerHTML='<div class="note" style="margin:0 0 8px">'+t('pickf')+'</div>';
 folderNames.forEach(n=>{const l=document.createElement('label');l.className='chk';l.style.display='inline-flex';
  const c=document.createElement('input');c.type='checkbox';c.value=n;c.checked=!only||only.includes(n);
  c.onchange=()=>{const sel=[...box.querySelectorAll('input:checked')].map(x=>x.value);only=(sel.length===0||sel.length===folderNames.length)?null:sel;applyTexts()};
  l.appendChild(c);l.appendChild(document.createTextNode(' '+n));box.appendChild(l)});
 box.style.display='block'};
async function loadProfiles(){const p=await api('/api/profiles');const dl=$('proflist');dl.innerHTML='';window._profiles=p;Object.keys(p).forEach(k=>{const o=document.createElement('option');o.value=k;dl.appendChild(o)})}
$('bSaveProf').onclick=async()=>{const n=$('prof').value.trim();if(!n)return;await api('/api/profile',{name:n,settings:settings()});loadProfiles()};
$('prof').onchange=()=>{const p=(window._profiles||{})[$('prof').value];if(!p)return;
 if(p.destination)$('dest').value=p.destination;if(p.photos!=null)$('cP').checked=!!p.photos;if(p.videos!=null)$('cV').checked=!!p.videos;if(p.aae!=null)$('cA').checked=!!p.aae;if(p.verify!=null)$('cH').checked=!!p.verify;
 only=(p.folders&&p.folders.length)?p.folders:null;if(p.lang){lang=p.lang}if(p.dark!=null){theme=p.dark?'dark':'light'}applyTexts()};
(async()=>{applyTexts();const d=await api('/api/defaults');$('dest').value=d.destination;await loadProfiles();poll();setInterval(poll,700)})();
</script></body></html>
'@

function Send-Resp($ctx,$code,$ctype,$text){
  $bytes = [Text.Encoding]::UTF8.GetBytes($text)
  $r = $ctx.Response
  try {
    $r.StatusCode = $code; $r.ContentType = $ctype; $r.ContentLength64 = $bytes.Length
    $r.Headers.Add('Cache-Control','no-store'); $r.Headers.Add('X-Content-Type-Options','nosniff')
    $r.OutputStream.Write($bytes,0,$bytes.Length)
  } finally { try { $r.OutputStream.Close() } catch {} }
}
function Send-Json($ctx,$obj,$code=200){ Send-Resp $ctx $code 'application/json; charset=utf-8' (ConvertTo-Json -InputObject $obj -Depth 6 -Compress) }

function Get-WebState {
  $p = $script:Prog
  return [ordered]@{
    version=$script:Version; running=$script:Running; paused=$script:Paused
    pct=$p.pct; i=$p.i; n=$p.n; name=$p.name; eta=$p.eta; ok=$p.ok; skipped=$p.skipped; failed=$p.failed; mb=$p.mb
    log=@($script:WebLog | Select-Object -Last 400); report=$script:LastReport; base=$script:LastBase; msg=$script:Msg
  }
}

function Read-Body($req){
  if (-not $req.HasEntityBody) { return $null }
  $sr = New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)
  $txt = $sr.ReadToEnd(); $sr.Close()
  if (-not $txt) { return $null }
  try { return ($txt | ConvertFrom-Json) } catch { return $null }
}

function Show-FolderDialog {
  try {
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($d.ShowDialog() -eq 'OK') { return $d.SelectedPath }
  } catch {}
  return ''
}

function Handle-Web($ctx){
  $req = $ctx.Request
  $path = $req.Url.AbsolutePath
  $hostH = [string]$req.Headers['Host']
  if ($hostH -notmatch '^(127\.0\.0\.1|localhost)(:\d+)?$') { Send-Resp $ctx 403 'text/plain' 'forbidden'; return }
  $origin = [string]$req.Headers['Origin']
  if ($origin -and ($origin -notmatch '^http://(127\.0\.0\.1|localhost)(:\d+)?$')) { Send-Resp $ctx 403 'text/plain' 'forbidden'; return }
  if ($path -eq '/') {
    if ($req.QueryString['t'] -ne $script:WebToken) { Send-Resp $ctx 403 'text/plain' 'forbidden'; return }
    Send-Resp $ctx 200 'text/html; charset=utf-8' ($script:WebHtml.Replace('__TOKEN__',$script:WebToken)); return
  }
  if ([string]$req.Headers['X-Token'] -ne $script:WebToken) { Send-Resp $ctx 403 'text/plain' 'forbidden'; return }
  $b = Read-Body $req
  if ($b -and $b.lang -and ($b.lang -eq 'ar' -or $b.lang -eq 'en')) { $script:Lang = $b.lang }
  elseif ($req.QueryString['lang'] -eq 'ar' -or $req.QueryString['lang'] -eq 'en') { $script:Lang = $req.QueryString['lang'] }
  switch ($path) {
    '/api/state' { $script:LastPoll = Get-Date; $script:Polled = $true; Send-Json $ctx (Get-WebState) }
    '/api/defaults' { $docs = [Environment]::GetFolderPath('MyDocuments'); if (-not $docs) { $docs = [Environment]::GetFolderPath('UserProfile') }; if (-not $docs) { $docs = $HOME }; Send-Json $ctx @{ destination = (Join-Path $docs 'iPhone-backup') } }
    '/api/profiles' { $all = Read-Profiles; if ($null -eq $all) { Send-Resp $ctx 200 'application/json; charset=utf-8' '{}' } else { Send-Json $ctx $all } }
    '/api/profile' { if ($b -and $b.name) { Save-Profile ([string]$b.name) ([ordered]@{ destination=$b.settings.destination; photos=[bool]$b.settings.photos; videos=[bool]$b.settings.videos; aae=[bool]$b.settings.aae; verify=[bool]$b.settings.verify; folders=@($b.settings.folders); lang=$b.settings.lang; dark=[bool]$b.settings.dark }) }; Send-Json $ctx @{ok=$true} }
    '/api/folders' {
      $dev = $null; try { $dev = Get-DeviceRoot } catch {}
      if ($null -eq $dev) { Send-Json $ctx @{ error = (L 'nodev') }; return }
      if ($null -eq $dev.Node) { Send-Json $ctx @{ error = (L 'empty') }; return }
      $names = @(); foreach ($x in (Get-DcimFolders $dev)) { foreach ($y in @($x)) { if ($y) { $names += [string]$y } } }
      if ($names.Count -eq 0) { Send-Json $ctx @{ error = (L 'empty') }; return }
      Send-Json $ctx @{ folders = $names }
    }
    '/api/browse' { Send-Json $ctx @{ path = (Show-FolderDialog) } }
    '/api/start' {
      if ($script:Running) { Send-Json $ctx @{ error = 'A backup is already running.' }; return }
      if (-not $b -or -not $b.destination) { Send-Json $ctx @{ error = 'Choose a folder to save to.' }; return }
      $f = @(); if ($b.folders) { $f = @($b.folders | ForEach-Object { [string]$_ }) }
      $script:Running = $true; $script:Msg = ''
      $script:Job = @{ kind='backup'; dest=[string]$b.destination; photos=[bool]$b.photos; videos=[bool]$b.videos; aae=[bool]$b.aae; verify=[bool]$b.verify; folders=$(if($f.Count){$f}else{$null}) }
      Send-Json $ctx @{ok=$true}
    }
    '/api/restore' {
      if ($script:Running) { Send-Json $ctx @{ error = 'A job is already running.' }; return }
      if (-not $b -or -not $b.path -or -not (Test-Path -LiteralPath ([string]$b.path))) { Send-Json $ctx @{ error = 'Folder not found.' }; return }
      $script:Running = $true; $script:Msg = ''
      $script:Job = @{ kind='restore'; path=[string]$b.path }
      Send-Json $ctx @{ok=$true}
    }
    '/api/pause' { if ($script:Running) { $script:Paused = -not $script:Paused }; Send-Json $ctx @{ok=$true} }
    '/api/stop' { if ($script:Running) { $script:Stop = $true }; Send-Json $ctx @{ok=$true} }
    '/api/open' { if ($script:LastBase -and $script:IsWin) { Start-Process explorer.exe $script:LastBase }; Send-Json $ctx @{ok=$true} }
    '/api/apple' { if ($script:IsWin) { Start-Process 'https://apps.microsoft.com/detail/9np83lwlpz9k' }; Send-Json $ctx @{ok=$true} }
    '/api/schedule' {
      $time = if ($b -and $b.time) { [string]$b.time } else { 'off' }
      $dest = if ($b -and $b.destination) { [string]$b.destination } else { '' }
      $r = Set-BackupSchedule $time $dest
      Send-Json $ctx $r
    }
    '/api/quit' { $script:Stop = $true; $script:Quit = $true; Send-Json $ctx @{ok=$true} }
    default { Send-Resp $ctx 404 'text/plain' 'not found' }
  }
}

function Service-Web {
  if ($null -eq $script:Pending) { return }
  $guard = 0
  while ($script:Pending.IsCompleted -and $guard -lt 50) {
    $guard++
    $ctx = $null
    try { $ctx = $script:Pending.Result } catch {}
    try { $script:Pending = $script:Listener.GetContextAsync() } catch { $script:Pending = $null }
    if ($ctx) { try { Handle-Web $ctx } catch { try { Send-Resp $ctx 500 'text/plain' 'error' } catch {} } }
    if ($null -eq $script:Pending) { break }
  }
}

function Run-Job($j){
  $script:Running = $true; $script:Stop = $false; $script:Paused = $false
  $script:WebLog.Clear(); $script:LastReport = ''; $script:Msg = ''
  $script:Prog = @{ pct=0; i=0; n=0; name=''; eta=''; ok=0; skipped=0; failed=0; mb=0 }
  Set-StayAwake $true
  try {
    if ($j.kind -eq 'backup') {
      $prog = { param($i,$n,$s,$name,$st,$eta)
        $pct = 0; if ($n -gt 0) { $pct = [int](100*$i/$n) }
        $script:Prog = @{ pct=$pct; i=$i; n=$n; name=$name; eta=$(if($null -ne $eta){Format-Eta $eta}else{''}); ok=$s.ok; skipped=$s.skipped; failed=$s.failed; mb=[math]::Round($s.bytes/1MB,1) }
        Service-Web }
      $r = Invoke-Backup $j.dest $j.photos $j.videos $j.aae $j.verify $j.folders $prog
      if (-not $r.ok) { $script:Msg = $r.msg }
      else { $script:LastBase = $r.base; $script:LastReport = $r.report; if ($r.stats.failed -eq 0 -and -not $r.stats.stopped -and -not $r.stats.disconnected) { $script:Prog.pct = 100 } }
    } else {
      & $script:Log 'Copying back to the iPhone (experimental)...'
      $rr = Invoke-Restore $j.path { param($m) & $script:Log $m }
      if (-not $rr.ok) { $script:Msg = $rr.msg }
      else {
        $conf = if ($rr.confirmed) { 'confirmed on the phone' } else { 'finished, but could not confirm every file on the phone' }
        & $script:Log ("Copied $($rr.count) file(s) to $($rr.where) ($conf). Check the iPhone.")
      }
    }
  } catch { $script:Msg = $_.Exception.Message }
  finally { Set-StayAwake $false; $script:Running = $false; $script:Paused = $false; $script:Stop = $false }
}

# ---- start the listener on 127.0.0.1 ----
$script:Listener = $null
$port = 0
$rand = New-Object System.Random
$tries = 0
if ($Port -gt 0) { $cands = @($Port) } else { $cands = @(1..30 | ForEach-Object { $rand.Next(49200, 65000) }) }
foreach ($pp in $cands) {
  $l = New-Object System.Net.HttpListener
  $l.Prefixes.Add("http://127.0.0.1:$pp/")
  try { $l.Start(); $script:Listener = $l; $port = $pp; break } catch { try { $l.Close() } catch {} }
}
if ($null -eq $script:Listener) { Write-Host 'Could not open a local port.'; exit 1 }
$script:Pending = $script:Listener.GetContextAsync()
$url = "http://127.0.0.1:$port/?t=$($script:WebToken)"
if ($WebInfoFile -ne '') { Set-Content -LiteralPath $WebInfoFile -Value $url -Encoding ASCII }
Write-Host "megiphone-backup web UI: $url"
if (-not $NoBrowser -and $script:IsWin) { try { Start-Process $url } catch {} }

while (-not $script:Quit) {
  Service-Web
  if ($script:Job) { $j = $script:Job; $script:Job = $null; Run-Job $j }
  Start-Sleep -Milliseconds 60
  if ((-not $script:Running) -and $script:Polled -and (((Get-Date) - $script:LastPoll).TotalMinutes -gt 15)) { break }
}
Start-Sleep -Milliseconds 300
try { Service-Web } catch {}
try { $script:Listener.Stop(); $script:Listener.Close() } catch {}
