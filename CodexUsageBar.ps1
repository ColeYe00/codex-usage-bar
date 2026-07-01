param(
    [int]$RefreshSeconds = 30,
    [string]$LogPath = "",
    [switch]$ForceShow
)

$ErrorActionPreference = "Stop"
function Write-UsageLog([string]$message) {
    if (-not $LogPath) { return }
    try { Add-Content -LiteralPath $LogPath -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')  $message" -Encoding UTF8 } catch { }
}
Write-UsageLog "Starting (PowerShell $($PSVersionTable.PSVersion), apartment $([Threading.Thread]::CurrentThread.ApartmentState))"

$createdNew = $false
$instanceMutex = New-Object Threading.Mutex($true, "Local\CodexUsageBarWidget", [ref]$createdNew)
if (-not $createdNew) {
    Write-UsageLog "Another widget instance is already running"
    exit 0
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Write-UsageLog "WPF assemblies loaded"

$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE ".codex" }
$manualCloseMarker = Join-Path $PSScriptRoot ".widget-manually-closed"
$closingBecauseCodex = $false

function Get-CodexSessionId {
    $process = Get-Process -Name "Codex" -ErrorAction SilentlyContinue |
        Where-Object {
            try { $_.Path -like "*\WindowsApps\OpenAI.Codex_*\app\Codex.exe" }
            catch { $false }
        } |
        Sort-Object StartTime |
        Select-Object -First 1
    if ($process) { return $process.StartTime.ToFileTimeUtc().ToString() }
    return ""
}

if ($ForceShow -and (Test-Path -LiteralPath $manualCloseMarker)) {
    Remove-Item -LiteralPath $manualCloseMarker -Force -ErrorAction SilentlyContinue
    Write-UsageLog "Manual launch requested; close suppression cleared"
} elseif (Test-Path -LiteralPath $manualCloseMarker) {
    $suppressedSession = (Get-Content -LiteralPath $manualCloseMarker -Raw -ErrorAction SilentlyContinue).Trim()
    $currentSession = Get-CodexSessionId
    if ($currentSession -and $currentSession -eq $suppressedSession) {
        Write-UsageLog "Manual-close suppression is active for this Codex session"
        exit 0
    }
    Remove-Item -LiteralPath $manualCloseMarker -Force -ErrorAction SilentlyContinue
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Codex Usage" Width="350" Height="154"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        MinWidth="310" MinHeight="140" MaxWidth="700" MaxHeight="350"
        Topmost="True" ShowInTaskbar="False" ResizeMode="CanResize">
  <Border x:Name="RootBorder" CornerRadius="15" Background="#CC171A20" BorderBrush="#32FFFFFF"
          BorderThickness="1" Padding="16">
    <Border.Effect>
      <DropShadowEffect BlurRadius="22" ShadowDepth="4" Opacity="0.38"/>
    </Border.Effect>
    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="28"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="18"/>
      </Grid.RowDefinitions>
      <Grid>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="Auto"/>
          <ColumnDefinition Width="28"/>
          <ColumnDefinition Width="28"/>
          <ColumnDefinition Width="32"/>
        </Grid.ColumnDefinitions>
        <TextBlock x:Name="TitleText" Text="CODEX" Foreground="#F2FFFFFF" FontSize="13"
                   FontWeight="SemiBold" VerticalAlignment="Center"/>
        <TextBlock x:Name="UpdateText" Grid.Column="1" Text="Updated --:--"
                   Foreground="#70FFFFFF" FontSize="10"
                   Margin="0,0,4,0" VerticalAlignment="Center"/>
        <Button x:Name="RefreshButton" Grid.Column="2" Content="&#x21BB;"
                Width="24" Height="24" Padding="0" FontSize="17"
                Foreground="#AFFFFFFF" Background="Transparent"
                BorderThickness="0" Cursor="Hand" ToolTip="Refresh now"/>
        <Button x:Name="ThemeButton" Grid.Column="3" Content="&#x263C;"
                Width="24" Height="24" Padding="0" FontSize="14"
                Foreground="#AFFFFFFF" Background="Transparent"
                BorderThickness="0" Cursor="Hand" ToolTip="Switch theme"/>
        <Button x:Name="CloseButton" Grid.Column="4" Content="&#x00D7;"
                Width="24" Height="24" Margin="8,0,0,0" Padding="0,-2,0,0"
                FontSize="18" Foreground="#AFFFFFFF" Background="Transparent"
                BorderThickness="0" Cursor="Hand" ToolTip="Close"/>
      </Grid>

      <Grid Grid.Row="1">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="74"/>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="46"/>
          <ColumnDefinition Width="52"/>
        </Grid.ColumnDefinitions>
        <TextBlock x:Name="PrimaryLabel" Text="5 HOURS" Foreground="#BFFFFFFF" FontSize="11" VerticalAlignment="Center"/>
        <Grid Grid.Column="1" Height="6" VerticalAlignment="Center">
          <Border x:Name="PrimaryTrack" CornerRadius="3" Background="#25FFFFFF"/>
          <ProgressBar x:Name="PrimaryBar" Minimum="0" Maximum="100" Height="6"
                       BorderThickness="0" Background="Transparent" Foreground="#7C83FF"/>
        </Grid>
        <TextBlock x:Name="PrimaryText" Grid.Column="2" Text="--%"
                   Foreground="White" FontSize="13" FontWeight="SemiBold"
                   HorizontalAlignment="Right" VerticalAlignment="Center"/>
        <TextBlock x:Name="PrimaryResetText" Grid.Column="3" Text="--:--"
                   Foreground="#9FFFFFFF" FontSize="12"
                   HorizontalAlignment="Right" VerticalAlignment="Center"/>
      </Grid>

      <Grid Grid.Row="2">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="74"/>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="46"/>
          <ColumnDefinition Width="52"/>
        </Grid.ColumnDefinitions>
        <TextBlock x:Name="SecondaryLabel" Text="7 DAYS" Foreground="#BFFFFFFF" FontSize="11" VerticalAlignment="Center"/>
        <Grid Grid.Column="1" Height="6" VerticalAlignment="Center">
          <Border x:Name="SecondaryTrack" CornerRadius="3" Background="#25FFFFFF"/>
          <ProgressBar x:Name="SecondaryBar" Minimum="0" Maximum="100" Height="6"
                       BorderThickness="0" Background="Transparent" Foreground="#4FD1A1"/>
        </Grid>
        <TextBlock x:Name="SecondaryText" Grid.Column="2" Text="--%"
                   Foreground="White" FontSize="13" FontWeight="SemiBold"
                   HorizontalAlignment="Right" VerticalAlignment="Center"/>
        <TextBlock x:Name="SecondaryResetText" Grid.Column="3" Text="--/--"
                   Foreground="#9FFFFFFF" FontSize="12"
                   HorizontalAlignment="Right" VerticalAlignment="Center"/>
      </Grid>

      <TextBlock x:Name="HintText" Grid.Row="3" Text="Reading local usage..."
                 Foreground="#70FFFFFF" FontSize="10" VerticalAlignment="Bottom"/>
      <ResizeGrip x:Name="ResizeHandle" Grid.Row="3"
                  HorizontalAlignment="Right" VerticalAlignment="Bottom"
                  Width="16" Height="16" Margin="0,0,-9,-9"
                  Foreground="#CCFFFFFF" Opacity="0.9">
        <ResizeGrip.Template>
          <ControlTemplate TargetType="ResizeGrip">
            <Grid Background="Transparent">
              <Path Data="M 2,15 L 15,2 M 7,15 L 15,7 M 12,15 L 15,12"
                    Stroke="{TemplateBinding Foreground}"
                    StrokeThickness="2" StrokeStartLineCap="Round"
                    StrokeEndLineCap="Round"/>
            </Grid>
          </ControlTemplate>
        </ResizeGrip.Template>
      </ResizeGrip>
    </Grid>
  </Border>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
Write-UsageLog "XAML loaded"
$primaryBar = $window.FindName("PrimaryBar")
$secondaryBar = $window.FindName("SecondaryBar")
$primaryText = $window.FindName("PrimaryText")
$secondaryText = $window.FindName("SecondaryText")
$primaryResetText = $window.FindName("PrimaryResetText")
$secondaryResetText = $window.FindName("SecondaryResetText")
$hintText = $window.FindName("HintText")
$updateText = $window.FindName("UpdateText")
$closeButton = $window.FindName("CloseButton")
$refreshButton = $window.FindName("RefreshButton")
$themeButton = $window.FindName("ThemeButton")
$rootBorder = $window.FindName("RootBorder")
$titleText = $window.FindName("TitleText")
$primaryLabel = $window.FindName("PrimaryLabel")
$secondaryLabel = $window.FindName("SecondaryLabel")
$primaryTrack = $window.FindName("PrimaryTrack")
$secondaryTrack = $window.FindName("SecondaryTrack")
$resizeHandle = $window.FindName("ResizeHandle")
$lightTheme = $false

function New-Brush([string]$color) {
    return [Windows.Media.BrushConverter]::new().ConvertFromString($color)
}

function Set-WidgetTheme([bool]$light) {
    $script:lightTheme = $light
    if ($light) {
        $rootBorder.Background = New-Brush "#D9FFFFFF"
        $rootBorder.BorderBrush = New-Brush "#321D3557"
        $titleText.Foreground = New-Brush "#FF101828"
        $primaryLabel.Foreground = New-Brush "#E6162A46"
        $secondaryLabel.Foreground = New-Brush "#E6162A46"
        $primaryText.Foreground = New-Brush "#FF101828"
        $secondaryText.Foreground = New-Brush "#FF101828"
        $primaryResetText.Foreground = New-Brush "#D91D4F7A"
        $secondaryResetText.Foreground = New-Brush "#D91D4F7A"
        $updateText.Foreground = New-Brush "#CC365A7C"
        $hintText.Foreground = New-Brush "#CC365A7C"
        $primaryTrack.Background = New-Brush "#241D3557"
        $secondaryTrack.Background = New-Brush "#241D3557"
        $themeButton.Foreground = New-Brush "#E6162A46"
        $refreshButton.Foreground = New-Brush "#E6162A46"
        $closeButton.Foreground = New-Brush "#E6162A46"
        $resizeHandle.Foreground = New-Brush "#FF163A5F"
        $resizeHandle.Opacity = 1
        $themeButton.Content = [char]0x263E
    } else {
        $rootBorder.Background = New-Brush "#CC171A20"
        $rootBorder.BorderBrush = New-Brush "#32FFFFFF"
        $titleText.Foreground = New-Brush "#F2FFFFFF"
        $primaryLabel.Foreground = New-Brush "#BFFFFFFF"
        $secondaryLabel.Foreground = New-Brush "#BFFFFFFF"
        $primaryText.Foreground = New-Brush "#FFFFFFFF"
        $secondaryText.Foreground = New-Brush "#FFFFFFFF"
        $primaryResetText.Foreground = New-Brush "#9FFFFFFF"
        $secondaryResetText.Foreground = New-Brush "#9FFFFFFF"
        $updateText.Foreground = New-Brush "#70FFFFFF"
        $hintText.Foreground = New-Brush "#70FFFFFF"
        $primaryTrack.Background = New-Brush "#25FFFFFF"
        $secondaryTrack.Background = New-Brush "#25FFFFFF"
        $themeButton.Foreground = New-Brush "#AFFFFFFF"
        $refreshButton.Foreground = New-Brush "#AFFFFFFF"
        $closeButton.Foreground = New-Brush "#AFFFFFFF"
        $resizeHandle.Foreground = New-Brush "#CCFFFFFF"
        $resizeHandle.Opacity = 0.9
        $themeButton.Content = [char]0x263C
    }
}

function Format-ResetTime($unixSeconds) {
    if (-not $unixSeconds) { return "" }
    $local = [DateTimeOffset]::FromUnixTimeSeconds([long]$unixSeconds).LocalDateTime
    return $local.ToString("M/d HH:mm")
}

function Get-LatestRateLimits {
    $roots = @(
        (Join-Path $codexHome "sessions"),
        (Join-Path $codexHome "archived_sessions")
    ) | Where-Object { Test-Path $_ }

    $files = Get-ChildItem $roots -Recurse -File -Filter "*.jsonl" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 30

    foreach ($file in $files) {
        $lines = Get-Content -LiteralPath $file.FullName -Tail 300 -ErrorAction SilentlyContinue
        for ($i = $lines.Count - 1; $i -ge 0; $i--) {
            if ($lines[$i] -notlike '*"rate_limits"*') { continue }
            try {
                $record = $lines[$i] | ConvertFrom-Json -ErrorAction Stop
                $limits = $record.payload.rate_limits
                if ($limits.primary) {
                    return [PSCustomObject]@{
                        Limits = $limits
                        SnapshotTime = if ($record.timestamp) {
                            [DateTimeOffset]::Parse($record.timestamp).LocalDateTime
                        } else {
                            $file.LastWriteTime
                        }
                    }
                }
            } catch { }
        }
    }
    return $null
}

function Update-Usage {
    $snapshot = Get-LatestRateLimits
    if (-not $snapshot) {
        $hintText.Text = "No usage snapshot yet"
        $updateText.Text = "Updated --:--"
        return
    }
    $limits = $snapshot.Limits

    $nowUnix = [DateTimeOffset]::Now.ToUnixTimeSeconds()
    $primaryResetPassed = $limits.primary.resets_at -and ([long]$limits.primary.resets_at -le $nowUnix)
    $secondaryResetPassed = $limits.secondary.resets_at -and ([long]$limits.secondary.resets_at -le $nowUnix)

    $primaryRemaining = if ($primaryResetPassed) {
        100
    } else {
        [math]::Max(0, [math]::Round(100 - [double]$limits.primary.used_percent))
    }
    $secondaryRemaining = if ($secondaryResetPassed) {
        100
    } else {
        [math]::Max(0, [math]::Round(100 - [double]$limits.secondary.used_percent))
    }
    $primaryBar.Value = $primaryRemaining
    $secondaryBar.Value = $secondaryRemaining
    $primaryText.Text = "$primaryRemaining%"
    $secondaryText.Text = "$secondaryRemaining%"
    $pReset = Format-ResetTime $limits.primary.resets_at
    $sReset = Format-ResetTime $limits.secondary.resets_at
    if ($primaryResetPassed) {
        $primaryResetText.Text = "Ready"
    } elseif ($limits.primary.resets_at) {
        $primaryResetText.Text = [DateTimeOffset]::FromUnixTimeSeconds(
            [long]$limits.primary.resets_at
        ).LocalDateTime.ToString("H:mm")
    }
    if ($secondaryResetPassed) {
        $secondaryResetText.Text = "Ready"
    } elseif ($limits.secondary.resets_at) {
        $secondaryResetText.Text = [DateTimeOffset]::FromUnixTimeSeconds(
            [long]$limits.secondary.resets_at
        ).LocalDateTime.ToString("M/d")
    }
    $updated = $snapshot.SnapshotTime.ToString("M/d HH:mm:ss")
    $updateText.Text = "Updated $updated"
    $hintText.Text = "Reset times shown on the right"
}

$menu = New-Object Windows.Controls.ContextMenu
$refreshItem = New-Object Windows.Controls.MenuItem
$refreshItem.Header = "Refresh now"
$refreshItem.Add_Click({ Update-Usage })
$exitItem = New-Object Windows.Controls.MenuItem
$exitItem.Header = "Exit"
$exitItem.Add_Click({ $window.Close() })
[void]$menu.Items.Add($refreshItem)
[void]$menu.Items.Add($exitItem)
$window.ContextMenu = $menu
$closeButton.Add_Click({ $window.Close() })
$refreshButton.Add_Click({ Update-Usage })
$themeButton.Add_Click({ Set-WidgetTheme (-not $script:lightTheme) })
$window.Add_Closed({
    if (-not $script:closingBecauseCodex) {
        try {
            Set-Content -LiteralPath $manualCloseMarker -Value (Get-CodexSessionId) -Encoding ASCII
            Write-UsageLog "Widget manually closed; suppressing restart until Codex exits"
        } catch { }
    }
})

$window.Add_MouseLeftButtonDown({
    if ($_.ClickCount -eq 2) { Update-Usage } else { $window.DragMove() }
})
$window.Add_Loaded({
    try {
        Write-UsageLog "Window Loaded event"
        $workArea = [System.Windows.SystemParameters]::WorkArea
        $window.Left = $workArea.Right - $window.Width - 18
        $window.Top = $workArea.Bottom - $window.Height - 18
        Update-Usage
        Write-UsageLog "Usage updated"
    } catch {
        Write-UsageLog "Loaded error: $($_.Exception.ToString())"
        $hintText.Text = "Read error - see CodexUsageBar.log"
    }
})

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds([math]::Max(10, $RefreshSeconds))
$timer.Add_Tick({ Update-Usage })
$timer.Start()

$lifecycleTimer = New-Object Windows.Threading.DispatcherTimer
$lifecycleTimer.Interval = [TimeSpan]::FromSeconds(2)
$lifecycleTimer.Add_Tick({
    $codexDesktopRunning = Get-Process -Name "Codex" -ErrorAction SilentlyContinue |
        Where-Object {
            try { $_.Path -like "*\WindowsApps\OpenAI.Codex_*\app\Codex.exe" }
            catch { $false }
        } |
        Select-Object -First 1
    if (-not $codexDesktopRunning) {
        Write-UsageLog "Codex desktop app closed; closing widget"
        $script:closingBecauseCodex = $true
        $window.Close()
    }
})
$lifecycleTimer.Start()

try {
    Write-UsageLog "Calling ShowDialog"
    $dialogResult = $window.ShowDialog()
    Write-UsageLog "ShowDialog returned: $dialogResult"
} catch {
    Write-UsageLog "Fatal error: $($_.Exception.ToString())"
    throw
}
