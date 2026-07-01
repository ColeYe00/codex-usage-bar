param(
    [int]$PollSeconds = 2
)

$ErrorActionPreference = "SilentlyContinue"
$legacyLog = Join-Path $PSScriptRoot "CodexUsageWatcher.log"
Remove-Item -LiteralPath $legacyLog -Force -ErrorAction SilentlyContinue

$createdNew = $false
$watcherMutex = New-Object Threading.Mutex($true, "Local\CodexUsageWatcher", [ref]$createdNew)
if (-not $createdNew) { exit 0 }

$widgetScript = Join-Path $PSScriptRoot "CodexUsageBar.ps1"
$manualCloseMarker = Join-Path $PSScriptRoot ".widget-manually-closed"

function Test-CodexDesktopRunning {
    return [bool](Get-Process -Name "Codex" -ErrorAction SilentlyContinue |
        Where-Object {
            try { $_.Path -like "*\WindowsApps\OpenAI.Codex_*\app\Codex.exe" }
            catch { $false }
        } |
        Select-Object -First 1)
}

function Test-WidgetRunning {
    $widgetMutex = New-Object Threading.Mutex($false, "Local\CodexUsageBarWidget")
    try {
        if ($widgetMutex.WaitOne(0)) {
            $widgetMutex.ReleaseMutex()
            return $false
        }
        return $true
    } catch {
        return $true
    } finally {
        $widgetMutex.Dispose()
    }
}

while ($true) {
    $codexRunning = Test-CodexDesktopRunning
    if (-not $codexRunning) {
        if (Test-Path -LiteralPath $manualCloseMarker) {
            Remove-Item -LiteralPath $manualCloseMarker -Force
        }
    } elseif (-not (Test-Path -LiteralPath $manualCloseMarker) -and -not (Test-WidgetRunning)) {
        Start-Process powershell.exe -WindowStyle Hidden -ArgumentList @(
            "-Sta", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", "`"$widgetScript`""
        )
    }
    Start-Sleep -Seconds ([math]::Max(1, $PollSeconds))
}
