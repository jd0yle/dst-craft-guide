# PowerShell downloader (thumb first, then redirect) with backoff
$BASE = Split-Path -Parent $MyInvocation.MyCommand.Path
$ICON_DIR = Join-Path $BASE "icons"
$MANIFEST = Join-Path $BASE "icons_manifest.txt"
New-Item -ItemType Directory -Force -Path $ICON_DIR | Out-Null

function UrlEncode([string]$s) { return [System.Uri]::EscapeDataString($s) }
$UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Safari/537.36"

function Try-Fetch([string]$url, [string]$outfile) {
    $delay = 1
    for ($attempt=1; $attempt -le 8; $attempt++) {
        try {
            $wc = New-Object System.Net.WebClient
            $wc.Headers.Add("User-Agent", $UA)
            $wc.Headers.Add("Referer", "https://dontstarve.wiki.gg/")
            $wc.Headers.Add("Accept", "*/*")
            $wc.DownloadFile($url, "$outfile.tmp")
            Move-Item -Force "$outfile.tmp" $outfile
            return $true
        } catch [System.Net.WebException] {
            $resp = $_.Exception.Response
            if ($resp -ne $null) {
                $code = [int]$resp.StatusCode
                if ($code -eq 404) { return $false }
                if ($code -eq 429 -or $code -eq 503) {
                    Start-Sleep -Seconds $delay
                    $delay = [Math]::Min(60, $delay * 2)
                    continue
                }
                return $false
            } else {
                Start-Sleep -Seconds $delay
                $delay = [Math]::Min(60, $delay * 2)
            }
        }
    }
    return $false
}

Get-Content $MANIFEST | ForEach-Object {
    $name = $_.Trim()
    if ([string]::IsNullOrWhiteSpace($name)) { return }
    $enc = UrlEncode($name)
    $thumb = "https://dontstarve.wiki.gg/images/thumb/$enc.png/40px-$enc.png"
    $redir = "https://dontstarve.wiki.gg/wiki/Special:Redirect/file/$enc.png"
    $out = Join-Path $ICON_DIR "$name.png"

    Write-Host "Fetching: $name … " -NoNewline
    if (Try-Fetch $thumb $out) {
        Write-Host "OK"
    } elseif (Try-Fetch $redir $out) {
        Write-Host "OK (redir)"
    } else {
        Write-Warning "MISS: $name"
    }
    Start-Sleep -Milliseconds 300
}
Write-Host "Done. Check icons/ for downloaded PNGs."
