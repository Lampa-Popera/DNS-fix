@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1
title DNS-fix: System Console

if not exist "%~dp0core" (
    echo [X] Core folder not found!
    pause
    exit /b
)

whoami /groups 2>nul | findstr /C:"S-1-16-12288" >nul
if not errorlevel 1 goto :lang_menu

echo [i] Requesting admin rights...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b

:lang_menu
cls
echo =======================================================
echo                  DNS-FIX SYSTEM v0.5
echo =======================================================
echo.
echo  Select language / Выберите язык / Абярыце мову:
echo  [1] English
echo  [2] Русский
echo  [3] Беларуская
echo  [4] Exit / Выход
echo.
set /p "LANG_CHOICE=Choice [1-4]: "

if "%LANG_CHOICE%"=="1" set "LANG=en" & goto :os_menu
if "%LANG_CHOICE%"=="2" set "LANG=ru" & goto :os_menu
if "%LANG_CHOICE%"=="3" set "LANG=be" & goto :os_menu
if "%LANG_CHOICE%"=="4" exit
goto :lang_menu

:os_menu
cls
echo =======================================================
echo                  DNS-FIX SYSTEM v0.5
echo =======================================================
echo.
if "%LANG%"=="en" goto :os_menu_en
if "%LANG%"=="ru" goto :os_menu_ru
if "%LANG%"=="be" goto :os_menu_be
goto :lang_menu

:os_menu_en
echo  Select your operating system:
echo  [1] Windows 10
echo  [2] Windows 11
echo  [3] Back
echo.
set /p "OS_CHOICE=Choice [1-3]: "
if "%OS_CHOICE%"=="1" set "OS_VER=win10" & goto :mode_menu
if "%OS_CHOICE%"=="2" set "OS_VER=win11" & goto :mode_menu
if "%OS_CHOICE%"=="3" goto :lang_menu
goto :os_menu_en

:os_menu_ru
echo  Выберите вашу операционную систему:
echo  [1] Windows 10
echo  [2] Windows 11
echo  [3] Назад
echo.
set /p "OS_CHOICE=Выбор [1-3]: "
if "%OS_CHOICE%"=="1" set "OS_VER=win10" & goto :mode_menu
if "%OS_CHOICE%"=="2" set "OS_VER=win11" & goto :mode_menu
if "%OS_CHOICE%"=="3" goto :lang_menu
goto :os_menu_ru

:os_menu_be
echo  Выберыце вашу аперацыйную сістэму:
echo  [1] Windows 10
echo  [2] Windows 11
echo  [3] Назад
echo.
set /p "OS_CHOICE=Выбар [1-3]: "
if "%OS_CHOICE%"=="1" set "OS_VER=win10" & goto :mode_menu
if "%OS_CHOICE%"=="2" set "OS_VER=win11" & goto :mode_menu
if "%OS_CHOICE%"=="3" goto :lang_menu
goto :os_menu_be

:mode_menu
cls
echo =======================================================
echo                  DNS-FIX SYSTEM v0.5
echo =======================================================
if "%LANG%"=="en" goto :mode_menu_en
if "%LANG%"=="ru" goto :mode_menu_ru
if "%LANG%"=="be" goto :mode_menu_be
goto :lang_menu

:mode_menu_en
echo  OS: %OS_VER%
echo -------------------------------------------------------
echo.
echo  Select testing mode:
echo  [1] Fast
echo  [2] Full
echo  [3] Reset DNS to DHCP
echo  [4] Back
echo.
set /p "MODE_CHOICE=Choice [1-4]: "
if "%MODE_CHOICE%"=="1" set "CONFIG_FILE=%~dp0modules\%OS_VER%_fast.txt" & goto :ask_domain
if "%MODE_CHOICE%"=="2" set "CONFIG_FILE=%~dp0modules\%OS_VER%_full.txt" & goto :ask_domain
if "%MODE_CHOICE%"=="3" goto :reset_dns
if "%MODE_CHOICE%"=="4" goto :os_menu
goto :mode_menu_en

:mode_menu_ru
echo  ОС: %OS_VER%
echo -------------------------------------------------------
echo.
echo  Выберите режим тестирования:
echo  [1] Быстрый
echo  [2] Расширенный
echo  [3] Вернуть настройки DNS (DHCP)
echo  [4] Назад
echo.
set /p "MODE_CHOICE=Выбор [1-4]: "
if "%MODE_CHOICE%"=="1" set "CONFIG_FILE=%~dp0modules\%OS_VER%_fast.txt" & goto :ask_domain
if "%MODE_CHOICE%"=="2" set "CONFIG_FILE=%~dp0modules\%OS_VER%_full.txt" & goto :ask_domain
if "%MODE_CHOICE%"=="3" goto :reset_dns
if "%MODE_CHOICE%"=="4" goto :os_menu
goto :mode_menu_ru

:mode_menu_be
echo  АС: %OS_VER%
echo -------------------------------------------------------
echo.
echo  Выберыце рэжым тэставання:
echo  [1] Шпаркі
echo  [2] Пашыраны
echo  [3] Вярнуць налады DNS (DHCP)
echo  [4] Назад
echo.
set /p "MODE_CHOICE=Выбар [1-4]: "
if "%MODE_CHOICE%"=="1" set "CONFIG_FILE=%~dp0modules\%OS_VER%_fast.txt" & goto :ask_domain
if "%MODE_CHOICE%"=="2" set "CONFIG_FILE=%~dp0modules\%OS_VER%_full.txt" & goto :ask_domain
if "%MODE_CHOICE%"=="3" goto :reset_dns
if "%MODE_CHOICE%"=="4" goto :os_menu
goto :mode_menu_be

:ask_domain
cls
echo =======================================================
echo                  DNS-FIX SYSTEM v0.5
echo =======================================================
if "%LANG%"=="en" goto :ask_domain_en
if "%LANG%"=="ru" goto :ask_domain_ru
if "%LANG%"=="be" goto :ask_domain_be

:ask_domain_en
echo  Select target:
echo  [1] YouTube (default)
echo  [2] Custom domain
echo.
set /p "SITE_CHOICE=Choice [1-2]: "
if "%SITE_CHOICE%"=="1" set "TARGET_DOMAIN=youtube.com" & goto :run_test
if "%SITE_CHOICE%"=="2" goto :ask_domain_custom_en
goto :ask_domain_en

:ask_domain_custom_en
echo.
set /p "TARGET_DOMAIN=Enter domain: "
if "!TARGET_DOMAIN!"=="" goto :ask_domain_en
set "TARGET_DOMAIN=!TARGET_DOMAIN:http://=!"
set "TARGET_DOMAIN=!TARGET_DOMAIN:https://=!"
set "TARGET_DOMAIN=!TARGET_DOMAIN:/=!"
goto :run_test

:ask_domain_ru
echo  Выберите цель для починки:
echo  [1] YouTube (по умолчанию)
echo  [2] Свой домен
echo.
set /p "SITE_CHOICE=Выбор [1-2]: "
if "%SITE_CHOICE%"=="1" set "TARGET_DOMAIN=youtube.com" & goto :run_test
if "%SITE_CHOICE%"=="2" goto :ask_domain_custom_ru
goto :ask_domain_ru

:ask_domain_custom_ru
echo.
set /p "TARGET_DOMAIN=Введите домен: "
if "!TARGET_DOMAIN!"=="" goto :ask_domain_ru
set "TARGET_DOMAIN=!TARGET_DOMAIN:http://=!"
set "TARGET_DOMAIN=!TARGET_DOMAIN:https://=!"
set "TARGET_DOMAIN=!TARGET_DOMAIN:/=!"
goto :run_test

:ask_domain_be
echo  Выберыце мэту для рамонту:
echo  [1] YouTube (па змаўчанні)
echo  [2] Свой дамен
echo.
set /p "SITE_CHOICE=Выбар [1-2]: "
if "%SITE_CHOICE%"=="1" set "TARGET_DOMAIN=youtube.com" & goto :run_test
if "%SITE_CHOICE%"=="2" goto :ask_domain_custom_be
goto :ask_domain_be

:ask_domain_custom_be
echo.
set /p "TARGET_DOMAIN=Увядзіце дамен: "
if "!TARGET_DOMAIN!"=="" goto :ask_domain_be
set "TARGET_DOMAIN=!TARGET_DOMAIN:http://=!"
set "TARGET_DOMAIN=!TARGET_DOMAIN:https://=!"
set "TARGET_DOMAIN=!TARGET_DOMAIN:/=!"
goto :run_test

:run_test
cls
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0core\engine.ps1" -Config "%CONFIG_FILE%" -Domain "%TARGET_DOMAIN%" -Lang "%LANG%"
echo.
pause
goto :mode_menu

:reset_dns
cls
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0core\engine.ps1" -Reset -Lang "%LANG%"
echo.
pause
goto :mode_menu