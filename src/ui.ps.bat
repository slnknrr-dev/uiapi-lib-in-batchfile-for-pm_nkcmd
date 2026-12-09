@rem ui: dialogs: message, input, open, save, folder, notification. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: msgbox input open save folder toast
@if not defined NKCMD_VER (@echo ui - part of nkcmd. Install it with: nkcmd pm add ui, then: nkcmd ui --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".ui.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.ui.bad%" == "0" (@set ".ui.bad="&@echo ui: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".ui.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -STA -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'ui'
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Fail([string]$s) { [Console]::Error.WriteLine("${PKG}: $s"); exit -1 }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$a = @($argv | Select-Object -Skip 1)
function Help {
  Say 'ui - dialogs: message, input, open, save, folder, notification'
  Say '  ui msgbox <text> [title] [--buttons B] [--icon I] [--timeout <sec>]'
  Say '        prints OK|CANCEL|ABORT|RETRY|IGNORE|YES|NO|TIMEOUT; errorlevel 1..7 as above, 0 on timeout'
  Say '        B: ok okcancel yesno yesnocancel retrycancel abortretryignore   I: info warning error question'
  Say '  ui input <prompt> [title] [default]   the text; errorlevel 1, or nothing and 0 on Cancel or empty'
  Say '  ui open [--multi] [--filter "Text|*.txt"] [--title T] [--dir D]   chosen paths; errorlevel = count'
  Say '  ui save [--filter F] [--title T] [--dir D] [--name N]             the path; errorlevel 1|0'
  Say '  ui folder [--title T] [--dir D]                                   the path; errorlevel 1|0'
  Say '  ui toast <title> <text> [--seconds <n>]   a notification balloon from the tray: OK TOAST'
}
$rest = @(); $o = @{}; $multi = $false
$WITHVAL = @{ '--buttons' = 1; '--icon' = 1; '--timeout' = 1; '--filter' = 1; '--title' = 1; '--dir' = 1; '--name' = 1; '--seconds' = 1 }
for ($i = 0; $i -lt $a.Count; $i++) {
  $x = $a[$i]
  if ($x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?') { Help; exit 0 }
  if ($x -eq '--multi') { $multi = $true; continue }
  if ($WITHVAL.ContainsKey($x)) { if ($i + 1 -ge $a.Count) { Fail "$x needs a value" }; $i++; $o[$x.Substring(2)] = $a[$i]; continue }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
$verb = ''; if ($rest.Count) { $verb = $rest[0].ToLower() }
function Opt($k, $d) { if ($o.ContainsKey($k)) { $o[$k] } else { $d } }
function Secs($k, $d) { $v = Opt $k $d; if ("$v" -notmatch '^\d+$') { Fail "--$k needs seconds" }; [int]$v }
switch ($verb) {
  'msgbox' {
    if ($rest.Count -lt 2) { Fail 'msgbox needs a text' }
    $BTN = @{ ok = 0; okcancel = 1; abortretryignore = 2; yesnocancel = 3; yesno = 4; retrycancel = 5 }
    $ICO = @{ none = 0; error = 16; question = 32; warning = 48; info = 64 }
    $bkey = (Opt 'buttons' 'ok').ToLower(); $ikey = (Opt 'icon' 'none').ToLower()
    if (-not $BTN.ContainsKey($bkey)) { Fail "unknown --buttons $bkey" }
    if (-not $ICO.ContainsKey($ikey)) { Fail "unknown --icon $ikey" }
    $title = 'nkcmd'; if ($rest.Count -ge 3) { $title = $rest[2] }
    $r = (New-Object -ComObject WScript.Shell).Popup($rest[1], (Secs 'timeout' 0), $title, $BTN[$bkey] + $ICO[$ikey] + 0x10000)
    $ANSWER = @{ 1 = 'OK'; 2 = 'CANCEL'; 3 = 'ABORT'; 4 = 'RETRY'; 5 = 'IGNORE'; 6 = 'YES'; 7 = 'NO'; -1 = 'TIMEOUT' }
    Say $ANSWER[[int]$r]; if ($r -lt 0) { exit 0 }; exit $r
  }
  'input' {
    if ($rest.Count -lt 2) { Fail 'input needs a prompt' }
    Add-Type -AssemblyName Microsoft.VisualBasic
    $title = 'nkcmd'; if ($rest.Count -ge 3) { $title = $rest[2] }
    $def = ''; if ($rest.Count -ge 4) { $def = $rest[3] }
    $s = [Microsoft.VisualBasic.Interaction]::InputBox($rest[1], $title, $def)
    if ($s -eq '') { exit 0 }; Say $s; exit 1
  }
  { $_ -eq 'open' -or $_ -eq 'save' -or $_ -eq 'folder' } {
    Add-Type -AssemblyName System.Windows.Forms
    if ($verb -eq 'folder') { $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = (Opt 'title' ''); $d.SelectedPath = (Opt 'dir' '') }
    else {
      if ($verb -eq 'open') { $d = New-Object Windows.Forms.OpenFileDialog; $d.Multiselect = $multi } else { $d = New-Object Windows.Forms.SaveFileDialog; $d.FileName = (Opt 'name' '') }
      $d.Filter = (Opt 'filter' 'All files|*.*'); $d.Title = (Opt 'title' ''); $d.InitialDirectory = (Opt 'dir' '')
    }
    if ($d.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { exit 0 }
    if ($verb -eq 'folder') { Say $d.SelectedPath; exit 1 }
    $count = 0; foreach ($p in $d.FileNames) { Say $p; $count++ }; exit $count
  }
  'toast' {
    if ($rest.Count -lt 3) { Fail 'toast needs a title and a text' }
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $secs = Secs 'seconds' 5
    $tray = New-Object Windows.Forms.NotifyIcon; $tray.Icon = [Drawing.SystemIcons]::Information; $tray.Visible = $true
    $tray.ShowBalloonTip($secs * 1000, $rest[1], $rest[2], [Windows.Forms.ToolTipIcon]::Info)
    Start-Sleep -Seconds $secs; $tray.Dispose()
    Say 'OK TOAST'; exit 0
  }
  '' { Fail 'no command (see: nkcmd ui --help)' }
  default { Fail "unknown command $verb" }
}
