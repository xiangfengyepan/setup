# Terminal setup for PowerShell 7: theme, icon ls, animated two-line prompt with git and system stats.
# Load it from your profile:  . "<path to repo>\powershell\setup.ps1"
# Colors, icons and speeds live in config.ps1 next to this file.

. (Join-Path $PSScriptRoot 'config.ps1')
$global:FileIcons = $FileIcons
$global:PromptIcons = $PromptIcons
$global:PromptIconColors = $PromptIconColors

# ---------------------------------------------------------------------------
# Theme: one palette ($ThemeRgb in config.ps1) for the prompt, typed commands, command output and gcc
# ---------------------------------------------------------------------------
$global:Theme = @{ Reset = "$([char]27)[0m"; Bold = "$([char]27)[1m"; Italic = "$([char]27)[3m" }
foreach ($k in $ThemeRgb.Keys) { $global:Theme[$k] = "$([char]27)[38;2;$($ThemeRgb[$k])m" }
$T = $global:Theme

# Output of common commands (tables, errors, warnings, progress)
$PSStyle.Formatting.TableHeader  = $T.Bold + $T.Blue
$PSStyle.Formatting.FormatAccent = $T.Magenta
$PSStyle.Formatting.Error        = $T.Red
$PSStyle.Formatting.ErrorAccent  = $T.Cyan
$PSStyle.Formatting.Warning      = $T.Yellow
$PSStyle.Formatting.Verbose      = $T.Gray
$PSStyle.Formatting.Debug        = $T.Gray
$PSStyle.Progress.Style          = $T.Magenta
$PSStyle.FileInfo.Directory      = $T.Bold + $T.Blue
$PSStyle.FileInfo.SymbolicLink   = $T.Cyan
$PSStyle.FileInfo.Executable     = $T.Green
foreach ($x in '.c', '.h', '.cpp', '.hpp', '.java', '.py', '.js', '.ts', '.ps1', '.psm1', '.psd1', '.sh') { $PSStyle.FileInfo.Extension[$x] = $T.Yellow }
foreach ($x in '.zip', '.tar', '.gz', '.tgz', '.7z', '.rar', '.nupkg', '.cab') { $PSStyle.FileInfo.Extension[$x] = $T.Red }
foreach ($x in '.o', '.obj', '.class', '.log') { $PSStyle.FileInfo.Extension[$x] = $T.Gray }

# ls / dir: minimal grid of "icon name" (ls.format.ps1xml). Objects are unchanged, so pipes still work;
# the classic table is still there with: ls | Format-Table. Icons: $FileIcons in config.ps1
function global:Format-FileIcon($item) {
    $reset = $global:Theme.Reset
    if ($item.LinkType) { return "🔗 $($PSStyle.FileInfo.SymbolicLink)$($item.Name)$reset" }
    if ($item -is [System.IO.DirectoryInfo]) { return "📁 $($PSStyle.FileInfo.Directory)$($item.Name)$reset" }
    $ext = $item.Extension.ToLower()
    $icon = $global:FileIcons[$item.Name.ToLower()] ?? $global:FileIcons[$ext] ?? '📄'
    $color = if ($ext -in '.exe', '.bat', '.cmd', '.com') { $PSStyle.FileInfo.Executable }
             elseif ($PSStyle.FileInfo.Extension.ContainsKey($ext)) { $PSStyle.FileInfo.Extension[$ext] }
             else { '' }
    "$icon $color$($item.Name)$reset"
}
Update-FormatData -PrependPath (Join-Path $PSScriptRoot 'ls.format.ps1xml')

# tree: folders and files as a tree, with the same icons and colors as ls. Folders first; hidden files only with -All.
#   tree [path] [-L n] [-a] [-d] [-h]   -L depth, -a hidden files, -d folders only, -h file sizes (4.2K, 12M)
#   Short flags combine like on Linux (tree -dha, tree -L2); -Depth, -All, -DirsOnly, -Size also work.
#   Windows-style arguments (tree /F, tree /A) run Windows' tree.com
function global:tree {
    # arguments are read by hand: PowerShell's parameter binding cannot split combined flags like -dha
    $Path = '.'; $Depth = [int]::MaxValue; $All = $false; $DirsOnly = $false; $Size = $false
    for ($i = 0; $i -lt $args.Count; $i++) {
        $a = "$($args[$i])"
        if ($a -like '/*') { & "$env:SystemRoot\System32\tree.com" @args; return }
        if ($a -match '^-(L|Depth)$') { $Depth = [int]$args[++$i] }
        elseif ($a -match '^-L(\d+)$') { $Depth = [int]$Matches[1] }
        elseif ($a -eq '-All') { $All = $true }
        elseif ($a -eq '-DirsOnly') { $DirsOnly = $true }
        elseif ($a -eq '-Size') { $Size = $true }
        elseif ($a -cmatch '^-[adh]+$') {
            foreach ($c in $a.Substring(1).ToCharArray()) {
                if ($c -eq 'a') { $All = $true } elseif ($c -eq 'd') { $DirsOnly = $true } else { $Size = $true }
            }
        }
        elseif ($a -like '-*') { Write-Error "tree: unknown option '$a' (use -L n, -a, -d, -h)"; return }
        else { $Path = $a }
    }
    $root = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    $g = $global:Theme.Gray; $r = $global:Theme.Reset
    $counts = @(0, 0)   # folders, files
    $hsize = {   # bytes -> tree -h style: 512, 4.2K, 12M
        param([double]$n)
        if ($n -lt 1024) { return "$n" }
        $u = 0; while ($n -ge 1024 -and $u -lt 4) { $n /= 1024; $u++ }
        $n.ToString($(if ($n -lt 10) { '0.0' } else { '0' }), [cultureinfo]::InvariantCulture) + 'BKMGT'[$u]
    }
    $walk = {
        param($dir, $prefix, $level)
        $items = @(Get-ChildItem -LiteralPath $dir.FullName -Force:$All -Directory:$DirsOnly -ErrorAction SilentlyContinue |
                   Sort-Object @{ Expression = { -not $_.PSIsContainer } }, Name)
        for ($i = 0; $i -lt $items.Count; $i++) {
            $item = $items[$i]; $last = $i -eq $items.Count - 1
            $sz = if ($Size -and -not $item.PSIsContainer) { "  $g$(& $hsize $item.Length)$r" }
            "$g$prefix$(if ($last) { '└── ' } else { '├── ' })$r$(Format-FileIcon $item)$sz"
            if ($item.PSIsContainer) {
                $counts[0]++
                # links are listed but not followed, so a link loop cannot recurse forever
                if ($level -lt $Depth -and -not $item.LinkType) { & $walk $item "$prefix$(if ($last) { '    ' } else { '│   ' })" ($level + 1) }
            } else { $counts[1]++ }
        }
    }
    Format-FileIcon $root
    & $walk $root '' 1
    ''
    if ($DirsOnly) { "$g$($counts[0]) folders$r" } else { "$g$($counts[0]) folders, $($counts[1]) files$r" }
}

# gcc / make compile errors
$env:GCC_COLORS = "error=01;38;2;$($ThemeRgb.Red):warning=01;38;2;$($ThemeRgb.Yellow):note=01;38;2;$($ThemeRgb.Cyan):" +
                  "caret=01;38;2;$($ThemeRgb.Green):locus=38;2;$($ThemeRgb.Blue):quote=38;2;$($ThemeRgb.Magenta)"

# ---------------------------------------------------------------------------
# Prompt
#   ╭─ 🌔 ~\path ⎇ main ↑1 +2 ~1 ?3          cpu 12%  gpu 3%  ram 61%  net ⇣12.3 ⇡0.40
#   ╰─❯
# ---------------------------------------------------------------------------
# Icon frames, colors and speeds: $PromptIcons, $PromptIconColors, $PromptIconMs, $PromptRefreshSeconds in config.ps1
$global:PromptFrame = 0
$global:PromptDefaultSpeed = $PromptIconMs, $PromptRefreshSeconds   # what Set-PromptSpeed with no arguments goes back to

# Git summary of a folder: branch, ahead/behind the remote, staged / modified / untracked counts.
# Returns plain text (for width math) and colored text; both empty outside a repo.
# Runs in the prompt and, while waiting, in a background thread so typing never lags.
$global:PromptGitBlock = {
    param($dir, $T)
    $status = git -C $dir status --porcelain=v2 --branch 2>$null
    if (-not $status) { return '', '' }
    $branch = ''; $ahead = 0; $behind = 0; $staged = 0; $modified = 0; $untracked = 0
    foreach ($l in $status) {
        if ($l.StartsWith('# branch.head ')) { $branch = $l.Substring(14) }
        elseif ($l.StartsWith('# branch.ab ')) { $a, $b = $l.Substring(12).Split(' '); $ahead = [int]$a; $behind = -[int]$b }
        elseif ($l -match '^[12u] (.)(.)') {
            if ($Matches[1] -ne '.') { $staged++ }
            if ($Matches[2] -ne '.') { $modified++ }
        }
        elseif ($l.StartsWith('? ')) { $untracked++ }
    }
    $plain = " ⎇ $branch"; $colored = " $($T.Magenta)⎇ $branch$($T.Reset)"
    foreach ($p in @(@('Cyan', '↑', $ahead), @('Cyan', '↓', $behind), @('Green', '+', $staged), @('Yellow', '~', $modified), @('Gray', '?', $untracked))) {
        if ($p[2]) { $plain += " $($p[1])$($p[2])"; $colored += " $($T[$p[0]])$($p[1])$($p[2])$($T.Reset)" }
    }
    $plain, $colored
}

# System stats sampler: runs forever in a background thread and fills the shared $S table
# (Cpu, Gpu, Ram in %, Down/Up in Mbps). The prompt only reads the latest values.
$global:PromptStatsBlock = {
    param($S)
    Add-Type -Namespace SetupPrompt -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
[StructLayout(LayoutKind.Sequential)] public struct MemStatus { public uint Length; public uint Load; public ulong A, B, C, D, E, F, G; }
[DllImport("kernel32.dll")] public static extern bool GlobalMemoryStatusEx(ref MemStatus m);
'@
    $prevIdle = 0L; $prevTotal = 0L; $prevRx = 0L; $prevTx = 0L; $prevT = $null
    while ($true) {
        if (-not $S.Paused) {
            try {
                # CPU: share of non-idle time since the last sample (kernel time includes idle)
                $idle = 0L; $kernel = 0L; $user = 0L
                [void][SetupPrompt.Native]::GetSystemTimes([ref]$idle, [ref]$kernel, [ref]$user)
                $total = $kernel + $user
                if ($prevTotal -and $total -gt $prevTotal) { $S.Cpu = [int](100 * (1 - ($idle - $prevIdle) / ($total - $prevTotal))) }
                $prevIdle = $idle; $prevTotal = $total

                $m = [SetupPrompt.Native+MemStatus]::new(); $m.Length = 64
                if ([SetupPrompt.Native]::GlobalMemoryStatusEx([ref]$m)) { $S.Ram = [int]$m.Load }

                # GPU: 3D engine use across all processes; no counters -> no GPU shown
                $g = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction SilentlyContinue |
                     Where-Object Name -like '*engtype_3D'
                $S.Gpu = if ($g) { [math]::Min(100, [int]($g | Measure-Object UtilizationPercentage -Sum).Sum) } else { $null }

                # Network: WiFi adapters; without WiFi, every connected adapter except loopback and tunnels
                $all = [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() | Where-Object OperationalStatus -eq 'Up'
                $nics = @($all | Where-Object NetworkInterfaceType -eq 'Wireless80211')
                if (-not $nics) { $nics = @($all | Where-Object { $_.NetworkInterfaceType -notin 'Loopback', 'Tunnel' }) }
                $rx = 0L; $tx = 0L
                foreach ($n in $nics) { $st = $n.GetIPStatistics(); $rx += $st.BytesReceived; $tx += $st.BytesSent }
                $now = [DateTime]::UtcNow
                if ($prevT) {
                    $sec = ($now - $prevT).TotalSeconds
                    # 0.0, not 0: with an int first argument PowerShell picks Max(int, int) and rounds the speed away
                    $S.Down = [math]::Max(0.0, ($rx - $prevRx) * 8 / 1e6 / $sec)
                    $S.Up = [math]::Max(0.0, ($tx - $prevTx) * 8 / 1e6 / $sec)
                }
                $prevRx = $rx; $prevTx = $tx; $prevT = $now
            } catch { }
        }
        Start-Sleep -Milliseconds ([int]($S.Seconds * 1000))
    }
}
$global:PromptStats = [hashtable]::Synchronized(@{ Seconds = $PromptRefreshSeconds; Paused = $false })

# Stats text: "  cpu 12%  gpu 3%  ram 61%  net ⇣12.3 ⇡0.40" (plain and colored), items 2 spaces apart;
# empty until the first samples
function global:Get-PromptStatsText {
    $S = $global:PromptStats; $T = $global:Theme
    # nothing until cpu and network have their second sample: a partial (shorter) line could fit
    # in a narrow window and then vanish once the full line arrives
    if ($null -eq $S.Cpu -or $null -eq $S.Down) { return '', '' }
    $plain = ''; $colored = ''
    foreach ($p in @(@('cpu', $S.Cpu), @('gpu', $S.Gpu), @('ram', $S.Ram))) {
        if ($null -eq $p[1]) { continue }
        $c = if ($p[1] -ge 80) { $T.Red } elseif ($p[1] -ge 50) { $T.Yellow } else { $T.Green }
        $plain += "  $($p[0]) $($p[1])%"; $colored += "  $($T.Gray)$($p[0])$($T.Reset) $c$($p[1])%$($T.Reset)"
    }
    if ($null -ne $S.Down) {
        # Mbps with more decimals when small, so light traffic does not round to 0.0
        $f = { param($v) $v.ToString($(if ($v -lt 1) { '0.00' } elseif ($v -lt 10) { '0.0' } else { '0' }), [cultureinfo]::InvariantCulture) }
        $net = "⇣$(& $f $S.Down) ⇡$(& $f $S.Up)"
        $plain += "  net $net"; $colored += "  $($T.Gray)net$($T.Reset) $($T.Cyan)$net$($T.Reset)"
    }
    $plain, $colored
}

# Line 1 of the prompt, plain (for width math) and colored. Stats are pushed to the right edge
# (one column of margin) and only shown when they fit; in a narrow window they are left out.
function global:Get-PromptLine1 {
    $T = $global:Theme
    $icon, $iconColored = Get-PromptIcon
    $sp, $sc = Get-PromptStatsText
    $left = "╭─ $icon $($global:PromptPath)$($global:PromptGitPlain)"
    $width = try { [Console]::BufferWidth } catch { 0 }   # no console: no stats
    $free = $width - 1 - $left.Length - $sp.Length
    if ($free -lt 0 -or -not $sp) { $sp = ''; $sc = ''; $free = 0 }   # no stats: no padding either
    $global:PromptLine1Key = "$($global:PromptGitPlain)|$sp"
    $pad = ' ' * $free
    "$left$pad$sp",
    "$($T.Gray)╭─$($T.Reset) $iconColored $($T.Blue)$($global:PromptPath)$($T.Reset)$($global:PromptGit)$pad$sc"
}

# Current icon frame, plain and colored. The frame counter only grows, so icons and colors
# ($PromptIconColors) each step once per tick even when the two lists have different lengths.
function global:Get-PromptIcon {
    $f = $global:PromptFrame; $icons = $global:PromptIcons; $colors = $global:PromptIconColors
    $icon = $icons[$f % $icons.Count]
    $icon, "$($global:Theme[$colors[$f % $colors.Count]])$icon$($global:Theme.Reset)"
}

function prompt {
    $ok = $?                 # must be first: any command below resets it
    $code = $LASTEXITCODE    # git calls below overwrite it; restored at the end
    $T = $global:Theme

    # a refresh started for the previous prompt may belong to another folder: drop it
    if ($global:PromptGitJob) { Remove-Job $global:PromptGitJob -Force; $global:PromptGitJob = $null }

    $global:PromptDir = $executionContext.SessionState.Path.CurrentLocation.ProviderPath
    $path = $executionContext.SessionState.Path.CurrentLocation.Path
    if ($path.StartsWith($HOME, 'OrdinalIgnoreCase')) { $path = '~' + $path.Substring($HOME.Length) }
    $global:PromptPath = $path
    $global:PromptGitPlain, $global:PromptGit = & $global:PromptGitBlock $global:PromptDir $T

    $arrow = if ($ok) { "$($T.Green)❯$($T.Reset)" } else { "$($T.Red)❯$($T.Reset)" }
    $global:LASTEXITCODE = $code

    $plain, $line1 = Get-PromptLine1
    $nl = ''
    try {
        # start on a fresh line if the last output did not end with one, so the icon is always at column 3
        if ([Console]::CursorLeft -ne 0) { $nl = "`n" }
        $global:PromptLine1Rows = [math]::Ceiling($plain.Length / [Console]::BufferWidth)
        $global:PromptIconLive = $true
    } catch { $global:PromptIconLive = $false }   # no real console (redirected output): no animation

    "$nl$line1`n$($T.Gray)╰─$($T.Reset)$arrow "
}

# ---------------------------------------------------------------------------
# Interactive terminals only: colors for what you type, the stats sampler, and the live prompt
# (icon every 400 ms; git and stats every 2 s, line 1 redrawn only when it changed).
# ---------------------------------------------------------------------------
if ($Host.Name -eq 'ConsoleHost' -and (Get-Module PSReadLine)) {
    Set-PSReadLineOption -Colors @{
        Command            = $T.Blue
        Parameter          = $T.Cyan
        String             = $T.Green
        Variable           = $T.Magenta
        Keyword            = $T.Magenta
        Number             = $T.Yellow
        Type               = $T.Cyan
        Operator           = $T.Gray
        Comment            = $T.Italic + $T.Gray
        Error              = $T.Red
        Emphasis           = $T.Yellow
        InlinePrediction   = $T.Gray
        ContinuationPrompt = $T.Gray
    }

    # stop the live prompt once a command starts, so the timer never writes into its output
    Set-PSReadLineKeyHandler -Key Enter -ScriptBlock {
        $global:PromptIconLive = $false
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
    }

    # Set-PromptSpeed 200 5  -> icon every 200 ms, git and stats every 5 s.
    # Stop-PromptAnimation / Start-PromptAnimation pause and resume everything.
    # PSReadLine runs timer events only about every 300 ms while it waits for keys, so faster icon speeds
    # show as roughly 300 ms here (bash has no such limit).
    function global:Set-PromptSpeed([int]$IconMs = $global:PromptDefaultSpeed[0], [double]$RefreshSeconds = $global:PromptDefaultSpeed[1]) {
        $global:PromptIconTimer.Interval = [math]::Max(1, $IconMs)
        $global:PromptRefreshSeconds = $RefreshSeconds
        $global:PromptGitDue = [DateTime]::UtcNow
        $global:PromptStats.Seconds = $RefreshSeconds
    }
    function global:Stop-PromptAnimation { $global:PromptAnimOn = $false; $global:PromptIconTimer.Stop(); $global:PromptStats.Paused = $true }
    function global:Start-PromptAnimation { $global:PromptAnimOn = $true; $global:PromptIconTimer.Start(); $global:PromptStats.Paused = $false }

    # Loading this file again (". $PROFILE") must not leave the previous timer and sampler running: the old timer
    # would keep animating at the old speed and Set-PromptSpeed would only change the new one.
    Get-EventSubscriber | Where-Object { $_.SourceObject -is [System.Timers.Timer] -and $_.Action.Command -match 'PromptIconLive' } |
        ForEach-Object { $_.SourceObject.Stop(); Unregister-Event -SubscriptionId $_.SubscriptionId; Remove-Job -Id $_.Action.Id -Force -ErrorAction SilentlyContinue }
    Get-Job -Name PromptStats -ErrorAction SilentlyContinue | Remove-Job -Force

    $null = Start-ThreadJob -Name PromptStats -ScriptBlock $global:PromptStatsBlock -ArgumentList $global:PromptStats

    # One-shot timer, re-armed after each tick: ticks can never pile up while PowerShell is busy,
    # and a new speed applies from the next tick.
    $global:PromptIconTimer = [System.Timers.Timer]::new($PromptIconMs)
    $global:PromptIconTimer.AutoReset = $false
    $global:PromptAnimOn = $true
    Set-PromptSpeed $PromptIconMs $PromptRefreshSeconds

    $null = Register-ObjectEvent $global:PromptIconTimer Elapsed -Action {
        try {
            if (-not $global:PromptIconLive) { return }
            $line = $null; $pos = $null
            [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$pos)
            # input spans several rows: line 1's row is no longer known, skip this tick
            if ($line.Contains("`n") -or $line.Length + 4 -ge [Console]::BufferWidth) { return }

            $x = [Console]::CursorLeft; $y = [Console]::CursorTop
            # Only draw while the cursor sits in the input, right after "╰─❯ ". The timer can fire after prompt()
            # returns but before the prompt is on screen; the cursor is then below the old command, and drawing
            # one row up would overwrite that command line (the "??" bug).
            if ($x -ne 4 + $pos) { return }
            $row = $y - $global:PromptLine1Rows
            if ($row -lt 0) { return }

            $global:PromptFrame++
            $null, $iconColored = Get-PromptIcon

            # pick up a finished git refresh, or start the next one when it is due (by the clock, not by ticks)
            $job = $global:PromptGitJob
            if ($job -and $job.State -in 'Completed', 'Failed') {
                if ($job.State -eq 'Completed') { $global:PromptGitPlain, $global:PromptGit = Receive-Job $job }
                Remove-Job $job -Force; $global:PromptGitJob = $null
            }
            elseif (-not $job -and [DateTime]::UtcNow -ge $global:PromptGitDue) {
                $global:PromptGitDue = [DateTime]::UtcNow.AddSeconds($global:PromptRefreshSeconds)
                $global:PromptGitJob = Start-ThreadJob $global:PromptGitBlock -ArgumentList $global:PromptDir, $global:Theme
            }

            # redraw line 1 when git or stats changed (same height only: a taller line would shift the input),
            # otherwise just the icon
            $oldKey = $global:PromptLine1Key
            $plain, $colored = Get-PromptLine1
            $redraw = $global:PromptLine1Key -ne $oldKey -and
                      [math]::Ceiling($plain.Length / [Console]::BufferWidth) -eq $global:PromptLine1Rows

            $e = [char]27
            [Console]::Write("$e[?25l")
            if ($redraw) {
                [Console]::SetCursorPosition(0, $row)
                [Console]::Write("$colored$e[K")
            } else {
                [Console]::SetCursorPosition(3, $row)
                [Console]::Write($iconColored)
            }
            [Console]::SetCursorPosition($x, $y)
            [Console]::Write("$e[?25h")
        } catch { }
        finally { if ($global:PromptAnimOn) { $global:PromptIconTimer.Start() } }   # re-arm for the next tick
    }
    $global:PromptIconTimer.Start()
}
