[CmdletBinding()]
param(
    [string]$Config = "",
    [string]$Domain = "youtube.com",
    [switch]$Reset,
    [string]$Lang = "en"
)

$ErrorActionPreference = 'Continue'
$script:LogFile = Join-Path $env:TEMP 'fix-dns.log'

$csPath = Join-Path $PSScriptRoot "DnsEngine.cs"
if (Test-Path $csPath) {
    $csCode = Get-Content $csPath -Raw
    if (-not ([System.Management.Automation.PSTypeName]'DNSFix.ConfigValidator').Type) {
        Add-Type -TypeDefinition $csCode -Language CSharp -ErrorAction SilentlyContinue
    }
    
    if ([System.Management.Automation.PSTypeName]'DNSFix.ConfigValidator'.Type) {
        $valid = [DNSFix.ConfigValidator]::ValidateFile($Config)
        if ($valid -ne "OK") {
            Write-Host $valid -ForegroundColor Red
            Write-Host "Config file is corrupted. Aborting." -ForegroundColor Red
            exit 1
        }
    }
}

function Write-Line {
    param([string]$Text, [string]$Tone = 'Gray')
    try { Write-Host $Text -ForegroundColor $Tone } catch { Write-Host $Text }
    try {
        $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        [IO.File]::AppendAllText($script:LogFile, "[$stamp] $Text`r`n", (New-Object Text.UTF8Encoding($true)))
    } catch { }
}

function Get-DnsAnswerSafe {
    param([string]$Fqdn, [string]$Via, [int]$TimeoutSec = 5)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $r = Resolve-DnsName -Name $Fqdn -Type A -Server $Via -DnsOnly -ErrorAction Stop
        $ips = @($r | Where-Object { $_.Type -eq 'A' -and $_.IPAddress } | ForEach-Object { $_.IPAddress })
        $sw.Stop()
        return [pscustomobject]@{ Ips = $ips; Ms = [int]$sw.ElapsedMilliseconds; Ok = $true }
    } catch {
        $sw.Stop()
        return [pscustomobject]@{ Ips = @(); Ms = [int]$sw.ElapsedMilliseconds; Ok = $false }
    }
}

$names = @()
if ($Domain -eq 'youtube.com') {
    $names = @(
        'www.youtube.com', 'youtu.be', 'i.ytimg.com', 'ytimg.com', 'redirector.googlevideo.com',
        'yt3.ggpht.com', 'yt4.ggpht.com', 'yt3.googleusercontent.com', 'googlevideo.com',
        'jnn-pa.googleapis.com', 'wide-youtube.l.google.com', 'youtube-nocookie.com',
        'youtube-ui.l.google.com', 'youtube.com', 'youtubeembeddedplayer.googleapis.com',
        'youtubekids.com', 'youtubei.googleapis.com', 'yt-video-upload.l.google.com',
        'ytimg.l.google.com', 'www.google.com', 'www.gstatic.com'
    )
} else {
    $names = @($Domain)
    $testWww = Get-DnsAnswerSafe -Fqdn "www.$Domain" -Via "8.8.8.8" -TimeoutSec 3
    if ($testWww.Ok -and $testWww.Ips.Count -gt 0) { $names += "www.$Domain" }
}

function Test-DnsFull {
    param([string]$Dns)
    $totalMs = 0
    $totalIps = 0
    foreach ($n in $names) {
        $ans = Get-DnsAnswerSafe -Fqdn $n -Via $Dns -TimeoutSec 5
        $totalMs += $ans.Ms
        if (-not $ans.Ok -or $ans.Ips.Count -eq 0) { return [pscustomobject]@{ Ok = $false; Ms = $totalMs; Reason = "no answer for $n"; IpHits = $totalIps } }
        $badIps = @($ans.Ips | Where-Object { $_ -eq '0.0.0.0' -or $_ -eq '127.0.0.1' -or $_ -match '^10\.' -or $_ -match '^192\.168\.' -or $_ -match '^172\.(1[6-9]|2[0-9]|3[01])\.' -or $_ -match '^169\.254\.' })
        if ($badIps.Count -eq $ans.Ips.Count -and $ans.Ips.Count -gt 0) { return [pscustomobject]@{ Ok = $false; Ms = $totalMs; Reason = "fake IP for $n"; IpHits = $totalIps } }
        $totalIps += $ans.Ips.Count
    }
    return [pscustomobject]@{ Ok = $true; Ms = $totalMs; Reason = 'ok'; IpHits = $totalIps }
}

$targets = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.NetAdapter.Status -eq 'Up' -and $_.IPv4DefaultGateway -and $_.IPv4Address })
if ($targets.Count -eq 0) { $targets = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.NetAdapter.Status -eq 'Up' -and $_.IPv4Address }) }
if ($targets.Count -eq 0) { Write-Line '[X] No active IPv4 adapters.' 'Red'; exit 1 }

if ($Reset) {
    foreach ($tgt in $targets) {
        try { Set-DnsClientServerAddress -InterfaceIndex $tgt.InterfaceIndex -ResetServerAddresses -ErrorAction Stop; Write-Line ("  " + $tgt.InterfaceAlias + ": DHCP.") 'Green' } catch {}
    }
    Clear-DnsClientCache; ipconfig /flushdns | Out-Null; Write-Line '  Cache flushed.' 'Green'; exit 0
}

$isWin11 = $false
try { $b = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber; $isWin11 = ($b -ge 22000) } catch { }

$allDns = [ordered]@{}
$lines = Get-Content $Config
foreach ($line in $lines) {
    if ($line -match '^\s*([^,]+),([^,]+),([^,]+),([^,]+),?(.*)$') {
        $key = $matches[1].Trim()
        $allDns[$key] = @{ Title = $matches[2].Trim(); Primary = $matches[3].Trim(); Secondary = $matches[4].Trim(); Doh = $matches[5].Trim() }
    }
}

$working = @()
Write-Line ''
Write-Line "  --- DNS Test for $Domain ---" 'Cyan'
Write-Line ''

foreach ($key in $allDns.Keys) {
    $cfg = $allDns[$key]
    Write-Host ('  {0,-20} {1,-15} ' -f $cfg.Title, $cfg.Primary) -NoNewline -ForegroundColor DarkGray
    $r = Test-DnsFull -Dns $cfg.Primary
    if ($r.Ok) {
        Write-Host (' [OK] {0} ms' -f $r.Ms) -ForegroundColor Green
        $working += [pscustomobject]@{ Title = $cfg.Title; Primary = $cfg.Primary; Secondary = $cfg.Secondary; Doh = $cfg.Doh; Ms = $r.Ms }
    } else {
        Write-Host (' [FAIL: {0}]' -f $r.Reason) -ForegroundColor Red
    }
}

if ($working.Count -eq 0) { Write-Line '[X] No DNS resolved all required domains.' 'Red'; exit 1 }
$working = @($working | Sort-Object Ms)

Write-Line ''
Write-Line '  --- Top-3 best ---' 'Cyan'
$top3 = @($working | Select-Object -First 3)
for ($i=0; $i -lt $top3.Count; $i++) {
    $enc = if ($top3[$i].Doh -and $isWin11) { " (DoH)" } else { "" }
    Write-Line ('  [{0}] {1,-20} {2,-15} {3,6} ms{4}' -f ($i+1), $top3[$i].Title, $top3[$i].Primary, $top3[$i].Ms, $enc) 'White'
}

Write-Host ''
$choice = Read-Host "  Select DNS to apply [1-3] (4 = don't apply)"
$idx = 1
$parsed = 0
if ([int]::TryParse($choice, [ref]$parsed)) { if ($parsed -ge 1 -and $parsed -le $top3.Count) { $idx = $parsed } elseif ($parsed -eq 4) { $idx = 0 } }

if ($idx -eq 0) { Write-Line '  >>> Skipping apply. Test only.' 'Yellow'; exit 0 }

$best = $top3[$idx - 1]
Write-Line ("  >>> Applying: " + $best.Title + " (" + $best.Primary + ")") 'Cyan'

foreach ($tgt in $targets) {
    try {
        Set-DnsClientServerAddress -InterfaceIndex $tgt.InterfaceIndex -ServerAddresses @($best.Primary, $best.Secondary) -ErrorAction Stop
        Write-Line ("  " + $tgt.InterfaceAlias + ": settings updated.") 'Green'
    } catch {
        Write-Line ("  " + $tgt.InterfaceAlias + ": error.") 'Red'
    }
}

if ($best.Doh -and $isWin11) {
    $dohOk = $true
    foreach ($srv in @($best.Primary, $best.Secondary)) {
        try {
            $out = & netsh dns set encryption server=$srv dohtemplate=$($best.Doh) autoupgrade=yes udpfallback=yes 2>&1
            if ($LASTEXITCODE -ne 0) { $dohOk = $false }
        } catch { $dohOk = $false }
    }
    if ($dohOk) { Write-Line "  DoH enabled." 'Green' } else { Write-Line "  DoH failed to enable." 'Yellow' }
}

Clear-DnsClientCache; ipconfig /flushdns | Out-Null
Write-Line '  Cache flushed.' 'Green'