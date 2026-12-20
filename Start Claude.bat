@echo off
rem Starts Claude Code in this project folder. Keep Godot open on this project so Ziva can connect.
cd /d "%~dp0"
if not exist ".git" (
  claude "First-time setup: connect this folder to git as HANDOFF.md says (OPEN WORK, GitHub), then use the get_godot_errors tool from ziva-godot to check the project for errors, and tell me what you found."
) else (
  claude
)
if errorlevel 1 pause
