@echo off
rem Runs the app in Chrome (second window) and on Android (this window).
start "PocketInterview - Chrome" cmd /k "%~dp0run-chrome.bat"
call "%~dp0run-android.bat"
