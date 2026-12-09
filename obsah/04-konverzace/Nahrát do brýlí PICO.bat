@echo off
chcp 65001 >nul
setlocal EnableExtensions DisableDelayedExpansion
title Nahrát obsah učebny 04 do brýlí PICO
rem Nahraje tuto složku (obsah/04-konverzace) do hry SPŠSOL Academy ve všech připojených
rem brýlích PICO. Nejdřív obsah zkontroluje hra vedle složky (ZIP hry pro Windows), bez hry
rem přibalená kontrola ve složce _kontrola (balíček Obsah učitele, stejné hlášení jako hra),
rem a při chybě skončí. Hra v brýlích čte files/obsah/04-konverzace (user://); zápis přes adb a run-as.
rem Návod pro učitele: JAK-UPRAVOVAT.txt. Pro vývojáře: SPSSOL_HRA = cesta ke hře nebo ke Godotu,
rem SPSSOL_HRA_PROJEKT = složka projektu (pro Godot), SPSSOL_BEZ_PAUZY=1 = bez čekání na klávesu,
rem SPSSOL_JEN_KONTROLA=1 = skončí po kontrole a brýlí se nedotkne (tools/teacher_package.py).

rem Běžná edice a edice AI (ta umí repliky bez nahraného hlasu namluvit za běhu).
set "BALICKY=cz.academy.anglictina cz.academy.anglictina.ai"
set "OBSAH=%~dp0"
set "OBSAH=%OBSAH:~0,-1%"
set "DOCASNE=%TEMP%\spssol-obsah-04-%RANDOM%%RANDOM%"
set "ZARIZENI=/data/local/tmp/spssol-obsah-04"
set "HOTOVO=0"
set "SELHALO=0"
rem Nástroje Windows pevnou cestou: find a další unixové nástroje z Gitu v PATH by se chovaly jinak
rem (GNU find by místo počítání řádků procházel celý disk).
set "SYS=%SystemRoot%\System32"

echo.
echo  ==============================================================
echo   Nahrání obsahu učebny 04 (Konverzace v angličtině) do PICO
echo  ==============================================================
echo.
echo  Složka: "%OBSAH%"
echo.

rem --- Program adb (přibalený ve složce _adb) ---------------------------------
set "ADB="
if exist "%OBSAH%\_adb\adb.exe" set "ADB=%OBSAH%\_adb\adb.exe"
if not defined ADB for %%A in (adb.exe) do if not "%%~$PATH:A"=="" set "ADB=%%~$PATH:A"
if not defined ADB if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
if not defined ADB (
  echo  CHYBA: chybí program adb ^(složka _adb vedle tohoto skriptu^).
  echo  Rozbal znovu celý ZIP ^(balíček Obsah učitele nebo hru pro Windows^) a spusť skript ze složky obsah\04-konverzace.
  goto konec
)

rem --- Krok 1: kontrola obsahu (hra vedle složky, jinak přibalená kontrola) -------
echo  Krok 1 ze 3: kontroluji obsah složky...
set "HRA=%SPSSOL_HRA%"
for %%E in ("SPŠSOL Academy.exe" "SPSSOL-Academy-Anglictina-AI.exe" "SPSSOL-Academy-Anglictina.exe") do (
  if not defined HRA if exist "%OBSAH%\..\..\%%~E" set "HRA=%OBSAH%\..\..\%%~E"
)
set "KONTROLA=%OBSAH%\_kontrola"
set "ZPRAVA=%DOCASNE%-kontrola.txt"
if defined HRA goto kontrola_hrou
if exist "%KONTROLA%\python.exe" if exist "%KONTROLA%\kontrola.py" goto kontrola_balicku
echo  CHYBA: chybí kontrola obsahu ^(hra vedle složky obsah ani složka _kontrola^).
echo  Skript patří do složky obsah\04-konverzace v rozbaleném balíčku Obsah učitele
echo  nebo v rozbaleném ZIPu hry pro Windows. Rozbal celý ZIP znovu.
goto konec

:kontrola_balicku
rem Přibalený Python čte složku stejně jako hra; -I a soubor ._pth ho oddělí od jiného Pythonu v počítači.
"%KONTROLA%\python.exe" -I -B -X utf8 "%KONTROLA%\kontrola.py" "--check-content=%OBSAH%" "--check-content-report=%ZPRAVA%" >nul 2>&1
set "KOD=%ERRORLEVEL%"
if exist "%ZPRAVA%" goto zprava
echo  CHYBA: přibalená kontrola obsah nezkontrolovala ^(kód %KOD%^).
echo  Rozbal celý balíček Obsah učitele znovu; antivirus mohl zablokovat _kontrola\python.exe.
goto konec

:kontrola_hrou
"%SYS%\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "$a = @(); if ($env:SPSSOL_HRA_PROJEKT) { $a += '--path', ('\"' + $env:SPSSOL_HRA_PROJEKT + '\"') }; $a += '--headless', '--audio-driver', 'Dummy', '--', ('\"--check-content=' + $env:OBSAH + '\"'), ('\"--check-content-report=' + $env:ZPRAVA + '\"'); $p = Start-Process -FilePath $env:HRA -ArgumentList $a -PassThru -WindowStyle Hidden; $null = $p.Handle; if (-not $p.WaitForExit(120000)) { $p.Kill(); exit 3 }; exit $p.ExitCode"
set "KOD=%ERRORLEVEL%"
if exist "%ZPRAVA%" goto zprava
echo  CHYBA: hra obsah nezkontrolovala ^(kód %KOD%^).
echo  Starší verze hry kontrolu neumí: použij hru ze stejného ZIPu jako tuto složku.
goto konec

:zprava
echo.
type "%ZPRAVA%"
del "%ZPRAVA%" >nul 2>&1
if "%KOD%"=="2" goto konec
if not "%KOD%"=="0" (
  echo  Obsah má CHYBY ^(výše je soubor a řádek^). Oprav je v Poznámkovém bloku,
  echo  soubor ulož a spusť tento skript znovu. Do brýlí se nic nenahrálo.
  goto konec
)
if "%SPSSOL_JEN_KONTROLA%"=="1" (
  echo  Jen kontrola ^(SPSSOL_JEN_KONTROLA=1^): do brýlí se nic nenahrálo.
  goto konec
)

rem --- Krok 2: připojené brýle -----------------------------------------------------
echo  Krok 2 ze 3: hledám připojené brýle PICO...
"%ADB%" start-server >nul 2>&1
:hledat
set "PRIPOJENO=0"
set "NEPOVOLENO=0"
"%ADB%" devices > "%DOCASNE%-zarizeni.txt" 2>nul
for /f "usebackq skip=1 tokens=1,2" %%a in ("%DOCASNE%-zarizeni.txt") do (
  if "%%b"=="device" set /a PRIPOJENO+=1
  if "%%b"=="unauthorized" set /a NEPOVOLENO+=1
)
if not "%PRIPOJENO%"=="0" goto nahrat
echo.
if not "%NEPOVOLENO%"=="0" (
  echo  Brýle jsou připojené, ale tomuto počítači zatím nedůvěřují.
  echo  Nasaď je a v okně „Povolit ladění USB?“ zaškrtni „Vždy povolit z tohoto počítače“ a potvrď.
) else (
  echo  Žádné brýle nevidím.
  echo   1. Zapni brýle PICO a připoj je k počítači kabelem USB-C.
  echo   2. Jen poprvé: v brýlích zapni ladění USB. Nastavení - Obecné - O zařízení:
  echo      7x klepni na Verze softwaru; pak Nastavení - Vývojář - Ladění USB.
  echo      ^(anglicky Settings - General - About - Software Version; Developer - USB Debugging^)
  echo   3. Nasaď brýle a potvrď „Povolit ladění USB“ ^(Vždy povolit z tohoto počítače^).
)
if "%SPSSOL_BEZ_PAUZY%"=="1" goto konec
echo.
"%SYS%\choice.exe" /c ZK /n /m " Stiskni Z = zkusit znovu, K = konec: "
if errorlevel 2 goto konec
goto hledat

rem --- Krok 3: nahrání do všech brýlí ----------------------------------------------
:nahrat
echo.
echo  Krok 3 ze 3: nahrávám obsah do %PRIPOJENO% brýlí...
rem Jen textové soubory (bez skriptu, editoru, složky _adb a záloh editoru ve složkách _ a .).
"%SYS%\robocopy.exe" "%OBSAH%" "%DOCASNE%" *.txt /S /XD _* .* /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo  CHYBA: obsah se nepodařilo připravit k nahrání.
  goto konec
)
set "SOUBORU=0"
for /f %%n in ('dir /s /b /a-d "%DOCASNE%" ^| "%SYS%\find.exe" /c /v ""') do set "SOUBORU=%%n"
for /f "usebackq skip=1 tokens=1,2" %%a in ("%DOCASNE%-zarizeni.txt") do if "%%b"=="device" call :jedny %%a
echo.
if not "%HOTOVO%"=="0" (
  echo  HOTOVO: obsah je v %HOTOVO% brýlích.
  echo  Ve hře otevři v předsíni učebny 04 stránku Obsah učitele a stiskni Načíst obsah znovu,
  echo  nebo do učebny 04 vstup znovu. Pro Volný rozhovor s AI dej stejnou složku i na školní server.
)
if not "%SELHALO%"=="0" echo  Do %SELHALO% brýlí se obsah nenahrál ^(důvod je výše^).
goto konec

:jedny
set "SERIOVE=%~1"
set "MODEL=PICO"
set "HER=0"
set "USPECH=0"
"%ADB%" -s %SERIOVE% shell getprop ro.product.model > "%DOCASNE%-model.txt" 2>nul
for /f "usebackq delims=" %%m in ("%DOCASNE%-model.txt") do set "MODEL=%%m"
echo  - %MODEL% (…%SERIOVE:~-4%)
"%ADB%" -s %SERIOVE% shell rm -rf %ZARIZENI% >nul 2>&1
"%ADB%" -s %SERIOVE% push "%DOCASNE%" %ZARIZENI% > "%DOCASNE%-push.txt" 2>&1
if errorlevel 1 (
  echo    CHYBA při kopírování do brýlí:
  type "%DOCASNE%-push.txt"
  set /a SELHALO+=1
  exit /b
)
"%ADB%" -s %SERIOVE% shell chmod -R a+rX %ZARIZENI% >nul 2>&1
for %%B in (%BALICKY%) do call :edice %%B
"%ADB%" -s %SERIOVE% shell rm -rf %ZARIZENI% >nul 2>&1
if "%HER%"=="0" (
  echo    Hra SPŠSOL Academy v těchto brýlích není nainstalovaná, přeskakuji.
  set /a SELHALO+=1
  exit /b
)
if "%USPECH%"=="%HER%" (
  set /a HOTOVO+=1
) else (
  set /a SELHALO+=1
)
exit /b

:edice
set "BALICEK=%~1"
set "EDICE=běžná edice"
if "%BALICEK%"=="cz.academy.anglictina.ai" set "EDICE=edice AI"
"%ADB%" -s %SERIOVE% shell pm path %BALICEK% 2>nul | "%SYS%\find.exe" "package:" >nul
if errorlevel 1 exit /b
set /a HER+=1
rem Nová složka se připraví vedle staré a vymění se najednou; hra tak nikdy nečte půl složky.
"%ADB%" -s %SERIOVE% shell "run-as %BALICEK% sh -c 'mkdir -p files/obsah && rm -rf files/obsah/.nove files/obsah/.stare && cp -R %ZARIZENI% files/obsah/.nove && { mv files/obsah/04-konverzace files/obsah/.stare 2>/dev/null; mv files/obsah/.nove files/obsah/04-konverzace; } && rm -rf files/obsah/.stare && find files/obsah/04-konverzace -type f | wc -l'" > "%DOCASNE%-pocet.txt" 2>&1
set "NAHRANO="
for /f "usebackq tokens=1" %%n in ("%DOCASNE%-pocet.txt") do if not defined NAHRANO set "NAHRANO=%%n"
if "%NAHRANO%"=="%SOUBORU%" (
  echo    %EDICE%: nahráno %SOUBORU% souborů.
  set /a USPECH+=1
) else (
  echo    %EDICE%: CHYBA, hra obsah nepřevzala:
  type "%DOCASNE%-pocet.txt"
)
exit /b

:konec
if exist "%DOCASNE%" rmdir /s /q "%DOCASNE%" >nul 2>&1
del "%DOCASNE%-*.txt" >nul 2>&1
echo.
if not "%SPSSOL_BEZ_PAUZY%"=="1" pause
endlocal
