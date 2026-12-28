# Shared by the development commands. No changes to the user's installed editor.
function Resolve-GodotConsole {
    param([string]$Engine)
    if (!$Engine) { $Engine=$env:GODOT_EXE }
    if (!$Engine) {
        $meta=Join-Path $PSScriptRoot '../.godot/editor/project_metadata.cfg'
        if (Test-Path -LiteralPath $meta) {
            $item=Select-String -LiteralPath $meta -Pattern '^executable_path="(.+)"' | Select-Object -First 1
            if ($item) { $Engine=$item.Matches[0].Groups[1].Value }
        }
    }
    if (!$Engine -or !(Test-Path -LiteralPath $Engine)) {
        $Engine=Join-Path ([Environment]::GetFolderPath("Desktop")) "Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
    }
    if (!(Test-Path -LiteralPath $Engine)) { $Engine=(Get-Command godot -ErrorAction Stop).Source }
    $console=$Engine -replace '\.exe$','_console.exe'
    if (Test-Path -LiteralPath $console) { $Engine=$console }
    $version=(& $Engine --headless --version | Out-String).Trim()
    if ($version -notmatch '^4\.8\.stable') { throw "Godot 4.8 stable required. Found $version" }
    return $Engine
}
function Set-TemporaryGodotProfile {
    param([string]$Dir)
    $env:APPDATA=Join-Path $Dir 'Roaming'
    $env:LOCALAPPDATA=Join-Path $Dir 'Local'
    New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA -Force | Out-Null
}
function Write-UTF8Text {
    param([string]$Path,[string]$Text)
    [IO.File]::WriteAllText($Path,$Text,[Text.UTF8Encoding]::new($false))
}
