# Codex Usage Bar

English | [简体中文](README.md)

A lightweight floating Windows widget that displays the remaining Codex usage for the 5-hour and 7-day limits.

## Features

- Shows the remaining percentage for the 5-hour and 7-day windows
- Shows the latest snapshot time and reset time for each limit
- Opens automatically with Codex and closes when Codex exits
- Stays closed for the current Codex session after you dismiss it manually
- Dark and light themes
- Always-on-top, draggable, and resizable
- Refreshes usage every 30 seconds and checks Codex status every 2 seconds
- No third-party dependencies

## Requirements

- Windows 10 or Windows 11
- Codex for Windows
- Windows PowerShell 5.1 or later

## Quick Start

Download or clone the repository, then double-click:

```text
StartCodexUsageBar.cmd
```

The launcher starts the widget silently in the background without opening a terminal window.

## Enable Automatic Monitoring

The watcher starts the widget when Codex opens and closes it after Codex fully exits.

1. Press `Win + R`.
2. Enter `shell:startup` and press Enter.
3. Create a shortcut to `CodexUsageWatcher.vbs` in this repository.
4. Move the shortcut into the Startup folder.
5. Double-click `CodexUsageWatcher.vbs` once to start it immediately, or sign out and sign back in.

Do not move the project directory after creating the shortcut, or the shortcut will stop working.

## Controls

- Drag an empty area: move the widget
- Drag the bottom-right handle: resize the widget
- Click the refresh button or double-click the widget: refresh immediately
- Click the theme button: switch between dark and light themes
- Click `×`: close the widget and suppress it for the current Codex session
- Right-click the widget: refresh or exit

## Data Source and Privacy

The widget only reads local Codex session records from `%USERPROFILE%\.codex`. It calculates the remaining usage from the latest `rate_limits` snapshot.

- No OpenAI API key required
- No data is uploaded
- Codex session files are never modified
- The widget cannot purchase credits or change account settings

The displayed values come from the latest local snapshot. They are not fetched independently from a live billing API.

## Project Structure

```text
CodexUsageBar.ps1       Main widget
CodexUsageBar.vbs       Silent widget launcher
CodexUsageWatcher.ps1   Codex lifecycle watcher
CodexUsageWatcher.vbs   Silent watcher launcher
StartCodexUsageBar.cmd   Manual launcher
README.md               Chinese documentation
README_EN.md            English documentation
```

## Troubleshooting

### The widget does not appear

Make sure the Codex desktop app is running. If you dismissed the widget manually, double-click `StartCodexUsageBar.cmd` to force it to appear.

### No usage data is shown

Complete at least one Codex conversation so that a recent usage snapshot is written to the local session records.

### Code changes are not reflected

Close the widget, then run `StartCodexUsageBar.cmd` again.

### Disable automatic monitoring

Remove the shortcut to `CodexUsageWatcher.vbs` from the Windows Startup folder, then sign out or restart Windows.

## Contributing

Issues and pull requests are welcome. Before submitting a change, please verify startup, theme switching, resizing, and automatic monitoring on Windows PowerShell 5.1.
