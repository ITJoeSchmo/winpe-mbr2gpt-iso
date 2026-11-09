@echo off
wpeinit
powershell -ExecutionPolicy Bypass -File X:\Windows\System32\convert.ps1 -WindowStyle Maximized
wpeutil shutdown