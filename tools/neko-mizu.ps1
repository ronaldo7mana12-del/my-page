# 猫の先生（水のみ係）: タスクトレイに小さな猫を住ませ、1時間ごとに「水を飲もう」と知らせる。
# 動かす: powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File tools\neko-mizu.ps1
# 止める: 猫を右クリック →「おやすみ」、または同じコマンドに -Stop をつける。
param([switch]$Stop)

$me = $MyInvocation.MyCommand.Path

if ($Stop) {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" |
        Where-Object { $_.CommandLine -like "*neko-mizu.ps1*" -and $_.CommandLine -notlike "*-Stop*" } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    return
}

# 2匹目は住ませない
$mutex = New-Object System.Threading.Mutex($false, "Local\neko-mizu-sensei")
if (-not $mutex.WaitOne(0)) { return }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$IntervalMs = 60 * 60 * 1000

# 猫の顔を描く
function New-NekoIcon {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $fur  = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(240, 160, 70))
    $dark = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(60, 40, 30))
    $pink = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(250, 150, 170))
    $g.FillPolygon($fur, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 3, 14), (New-Object System.Drawing.Point 6, 1), (New-Object System.Drawing.Point 14, 9)))
    $g.FillPolygon($fur, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 29, 14), (New-Object System.Drawing.Point 26, 1), (New-Object System.Drawing.Point 18, 9)))
    $g.FillEllipse($fur, 2, 6, 28, 24)
    $g.FillEllipse($dark, 9, 15, 4, 5)
    $g.FillEllipse($dark, 19, 15, 4, 5)
    $g.FillPolygon($pink, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 14, 21), (New-Object System.Drawing.Point 18, 21), (New-Object System.Drawing.Point 16, 23)))
    $g.Dispose()
    [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = New-NekoIcon
$tray.Visible = $true

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $IntervalMs

function Reset-Neko {
    $timer.Stop()
    $timer.Start()
    $next = (Get-Date).AddMilliseconds($IntervalMs).ToString("HH:mm")
    $tray.Text = "猫の先生：次は $next に知らせるにゃ"
}

$timer.Add_Tick({
    $tray.ShowBalloonTip(15000, "猫の先生", "水を飲もう。飲んだら押してにゃ", [System.Windows.Forms.ToolTipIcon]::Info)
})

$drank = {
    Reset-Neko
    $tray.ShowBalloonTip(3000, "猫の先生", "えらいにゃ。また1時間後にね", [System.Windows.Forms.ToolTipIcon]::None)
}
$tray.Add_BalloonTipClicked($drank)
$tray.Add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { & $drank } })

$menu = New-Object System.Windows.Forms.ContextMenuStrip
[void]$menu.Items.Add("水を飲んだ", $null, $drank)
[void]$menu.Items.Add("おやすみ（止める）", $null, { $timer.Stop(); $tray.Visible = $false; [System.Windows.Forms.Application]::Exit() })
$tray.ContextMenuStrip = $menu

Reset-Neko
$tray.ShowBalloonTip(3000, "猫の先生", "住みはじめたにゃ。1時間ごとに水を知らせるね", [System.Windows.Forms.ToolTipIcon]::None)

[System.Windows.Forms.Application]::Run()

$tray.Dispose()
$mutex.ReleaseMutex()
