@echo off
rem Measures frame times in six scenes and writes benchmark.json next to this file.
"%~dp0LastShiftBelow.exe" -- --benchmark --frames=600 --warmup=120 "--out=%~dp0benchmark.json"
pause
