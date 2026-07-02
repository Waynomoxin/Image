@echo off
REM Drag one or more images onto this file to upload them to GitHub
REM and get their public raw links copied to your clipboard.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0upload.ps1" %*
