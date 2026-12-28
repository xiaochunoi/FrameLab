param(
    [string]$Engine,
    [string[]]$Only,
    [switch]$Rendered,
    [int]$Timeout=90
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/godot-console.ps1"
$src=(Resolve-Path -LiteralPath "$PSScriptRoot/..").Path
$Engine=Resolve-GodotConsole $Engine
$tag=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$out="$src/.local/regression/$tag"
$oldData=$env:APPDATA
$oldLocal=$env:LOCALAPPDATA
$oldQA=$env:TIDE_QA_DIR
$results=@()
$totals=0
$needsDrawing='combat_hud','force','idle','ocean','vfx','walk'
$all=Get-ChildItem -LiteralPath "$src/tests" -Filter '*.gd' -File | Where-Object {
    (Select-String -LiteralPath $_.FullName -SimpleMatch 'checks, ' -Quiet) -and (!$Only -or $_.BaseName -in $Only)
} | Sort-Object Name
if (!$all) { throw 'No assertion tests selected' }
$build=Select-String -LiteralPath "$src/project.godot" -Pattern '^config/version="(.+)"'
$version=$build.Matches[0].Groups[1].Value
try {
    New-Item -ItemType Directory -Path "$out/logs" -Force | Out-Null
    Write-Host "Reports $out"
    foreach ($test in $all) {
        $name=$test.BaseName
        $log="$out/logs/$name.log"
        $err="$out/logs/$name.stderr.log"
        $profile="$out/profiles/$name"
        Set-TemporaryGodotProfile $profile
        $env:TIDE_QA_DIR=$profile.Replace('\','/')
        $draw=$Rendered -or $name -in $needsDrawing
        $mode=if ($draw) { '--rendering-driver opengl3 --position -12000,-12000' } else { '--headless' }
        $seed=switch ($name) { 'boss_play' {'1-12,201-212'} 'combat_rules' {'31'} default {'31415'} }
        $cmd="$mode --audio-driver Dummy --path ""$src"" --script res://tests/$name.gd"
        $run=Start-Process -FilePath $Engine -ArgumentList $cmd -WorkingDirectory $src -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $err
        $null=$run.Handle
        $timeoutHit=!$run.WaitForExit($Timeout*1000)
        if ($timeoutHit) { $run.Kill(); $run.WaitForExit() }
        $text=[IO.File]::ReadAllText($log)+[IO.File]::ReadAllText($err)
        $match=[regex]::Match($text,'(\d+) checks, (\d+) failures')
        $count=[int]$match.Groups[1].Value
        $pass=(!$timeoutHit -and $run.ExitCode -eq 0 -and $count -gt 0 -and [int]$match.Groups[2].Value -eq 0 -and $text -notmatch '(?m)^FAIL |SCRIPT ERROR|(^|\s)ERROR:')
        $state=if ($pass) { 'PASS' } elseif ($timeoutHit) { 'TIMEOUT' } else { 'FAIL' }
        $totals+=$count
        $results+=[pscustomobject]@{Game=$version;Godot='4.8';Test=$name;Result=$state;Checks=$count;Seed=$seed;Rendered=[bool]$draw;Reproduce="& ./tools/regression.ps1 -Only $name"+$(if ($Rendered) {' -Rendered'});Log=$log;Errors=$err}
        $results | Export-Csv -LiteralPath "$out/results.csv" -Encoding UTF8 -NoTypeInformation
        Write-Host "$state  $name  $count"
    }
    $failed=@($results|Where-Object { $_.Result -ne 'PASS' })
    Write-Host "$($results.Count-$failed.Count)/$($results.Count) suites passed, $totals checks, $($failed.Count) failed"
    if ($failed.Count) {
        $failed | Format-Table Test,Result,Seed,Reproduce
        throw "Regression failed. See $out/results.csv"
    }
} finally {
    $env:APPDATA=$oldData
    $env:LOCALAPPDATA=$oldLocal
    $env:TIDE_QA_DIR=$oldQA
}
