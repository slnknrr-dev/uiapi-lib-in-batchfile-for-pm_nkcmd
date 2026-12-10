# ui: dialogs: message, input, open, save, folder, notification for nkcmd

| field | value |
|---|---|
| kind | package |
| name | ui |
| version | 0.1.0 |
| category | desktop |
| builds | ps |
| abi | 1 |

Shows standard Windows dialogs from a batch file and prints the answer: a message box with buttons and a timeout, a text input, file and folder pickers, a tray notification. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: PowerShell.

## Install

```bat
nkcmd pm add ui
```

From a local file instead of the index: `nkcmd pm add ui.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd ui msgbox <text> [title] [--buttons B] [--icon I] [--timeout <sec>]
      prints OK|CANCEL|ABORT|RETRY|IGNORE|YES|NO|TIMEOUT; errorlevel 1..7 as above, 0 on timeout
      B: ok okcancel yesno yesnocancel retrycancel abortretryignore   I: info warning error question
nkcmd ui input <prompt> [title] [default]   the text; errorlevel 1, or nothing and 0 on Cancel or empty
nkcmd ui open [--multi] [--filter "Text|*.txt"] [--title T] [--dir D]   chosen paths; errorlevel = count
nkcmd ui save [--filter F] [--title T] [--dir D] [--name N]             the path; errorlevel 1|0
nkcmd ui folder [--title T] [--dir D]                                   the path; errorlevel 1|0
nkcmd ui toast <title> <text> [--seconds <n>]   a notification balloon from the tray: OK TOAST
```

```bat
call nkcmd ui msgbox "Delete the old logs?" Cleanup --buttons yesno --icon question >NUL
if %errorlevel% == 6 del /q logs\*.log
for /f "delims=" %%f in ('nkcmd ui open --filter "Logs|*.log"') do echo chosen: %%f
```

The message box stays on top of other windows. Dialogs need an interactive desktop. The tests that show dialogs run only with `NKTEST_UI=1`; then a message box appears for one second and a notification for two.

From another batch file, call it with `call nkcmd ui ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\ui.nkpkg from every src\ui.<host>.bat; version from the table above
tests\test-ui.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `ui.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
