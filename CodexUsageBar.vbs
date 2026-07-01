Option Explicit

Dim shell, fso, folder, command
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

folder = fso.GetParentFolderName(WScript.ScriptFullName)
command = "powershell.exe -Sta -NoProfile -NonInteractive -ExecutionPolicy Bypass" _
    & " -WindowStyle Hidden -File """ & folder & "\CodexUsageBar.ps1"" -ForceShow"

shell.Run command, 0, False
