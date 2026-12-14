@echo off
rem Runs the app in Chrome (Windows).
cd /d "%~dp0"
call flutter pub get
call flutter run -d chrome
