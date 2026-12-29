@echo off
rem OpenGL renderer, for older graphics cards or driver problems with Vulkan.
start "" "%~dp0LastShiftBelow.exe" --rendering-method gl_compatibility
