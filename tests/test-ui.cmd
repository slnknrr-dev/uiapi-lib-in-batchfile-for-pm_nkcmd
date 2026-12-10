@rem ui tests through nkcmd. Usage: tests\test-ui.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\ui-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\ui.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" ui --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "ui - dialogs: message, input, open, save, folder, notification" "--help: first line"
@call "%N%" ui --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" ui msgbox >NUL 2>NUL
@call :rc -1 "msgbox without a text: -1"
@call "%N%" ui msgbox hi --buttons maybe >NUL 2>NUL
@call :rc -1 "unknown --buttons: -1"
@call "%N%" ui msgbox hi --timeout soon >NUL 2>NUL
@call :rc -1 "--timeout needs seconds: -1"
@call "%N%" ui toast only-title >NUL 2>NUL
@call :rc -1 "toast needs a title and a text: -1"
@call "%N%" ui paint >NUL 2>NUL
@call :rc -1 "unknown command: -1"
@if not "%NKTEST_UI%" == "1" (@echo # dialog checks skipped: set NKTEST_UI=1&@goto ui.done)
@call "%N%" ui msgbox "nkcmd test: closes by itself" "nkcmd test" --buttons yesno --timeout 1 >"%T%\o.txt"
@call :rc 0 "msgbox: timeout gives 0"
@call :first "TIMEOUT" "msgbox: TIMEOUT"
@call "%N%" ui toast "nkcmd test" "a notification for two seconds" --seconds 2 >"%T%\o.txt"
@call :first "OK TOAST" "toast"
:ui.done

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
