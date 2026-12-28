param(
    [string]$Engine,
    [string]$WorkRoot,
    [string]$Destination
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/godot-console.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$src=(Resolve-Path -LiteralPath "$PSScriptRoot/..").Path
$Engine=Resolve-GodotConsole $Engine
$tag='Tide-1.0.0-source'
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
if (!$WorkRoot) { $WorkRoot=Join-Path $env:TEMP 'TideSource' }
if (!$Destination) { $Destination=Join-Path (Split-Path $src -Parent) 'FrameLab-Releases' }
$work=[IO.Path]::GetFullPath("$WorkRoot/$stamp")
$stage="$work/FrameLab"
$restored="$work/recovered/FrameLab"
$release=[IO.Path]::GetFullPath("$Destination/$tag-$stamp")
$zip="$release/$tag.zip"
$oldData=$env:APPDATA
$oldLocal=$env:LOCALAPPDATA
try {
    New-Item -ItemType Directory -Path $stage,$release | Out-Null
    $files=@(
        '.gitattributes','.gitignore','AGENTS.md','README.md','project.godot','main.tscn','icon.png',
        'export_presets.cfg','*.gd','*.gd.uid','启动游戏.cmd','启动动作对比.cmd','一键回归.cmd',
        'art/*.png','art/hero/*.png','art/motion_v2/*.png','battle/*.gd','battle/*.gd.uid','battle/*.gdshader',
        'battle/audio/*.wav','battle/audio/.gdignore','fonts/NotoSansCJKsc-Regular.otf','fonts/Noto-OFL.txt',
        'tests/*.gd','tests/*.gd.uid','tools/*.gd','tools/*.gd.uid','tools/*.ps1','tools/开始游戏.txt',
        'previews/.gdignore','previews/*.gif','previews/*.mp4','previews/*.png',
        'source/.gdignore','source/*.png','source/raw/*.png','source/raw/*.webp','source/prompts/*.txt','source/generate.mjs',
        'source/motion_v2/*.png','source/motion_v2/*.json'
    )
    foreach ($pattern in $files) {
        foreach ($f in Get-ChildItem -Path "$src/$pattern" -File -Force) {
            if ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Link $($f.Name)" }
            $target=$stage+$f.FullName.Substring($src.Length)
            [IO.Directory]::CreateDirectory((Split-Path $target -Parent)) | Out-Null
            Copy-Item -LiteralPath $f.FullName -Destination $target
        }
    }
    $defaults='[meta]','version=1','','[choices]','tail=1','tide=1','geyser=0','charge=0','throw=1','finisher=0',''
    Write-UTF8Text "$stage/vfx_choices.cfg" ($defaults -join [char]10)
    $manifest=@{}
    foreach ($f in Get-ChildItem -LiteralPath $stage -Recurse -File -Force) {
        $name=$f.FullName.Substring($stage.Length+1).Replace('\','/')
        if ($name -match '(^|/)(\.env|\.git/|\.godot/|\.local/|timing\.json|tide_player\.cfg|technique\.cfg|.*\.bak$|.*\.log$|生图配置)') { throw "Private file $name" }
        if ($f.Extension -in '.md','.gd','.ps1','.mjs','.cmd','.txt','.cfg','.godot') {
            if (Select-String -LiteralPath $f.FullName -Pattern 'sk-[a-zA-Z0-9_/-]{24,}|(?i)Bearer\s+[A-Za-z0-9_.-]{24,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|(?i)IMAGE_API_KEY\s*=\s*[A-Za-z0-9_-]{12,}' -Quiet) { throw "Review possible credentials in $name" }
        }
        $manifest[$name]=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    }
    $lines=foreach ($key in $manifest.Keys|Sort-Object) { $manifest[$key]+'  '+$key }
    Write-UTF8Text "$release/files.sha256" ($lines -join [char]10)
    [IO.Compression.ZipFile]::CreateFromDirectory($stage,$zip,[IO.Compression.CompressionLevel]::Fastest,$true,[Text.Encoding]::UTF8)
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,"$work/recovered",[Text.Encoding]::UTF8)
    foreach ($key in $manifest.Keys) {
        if ((Get-FileHash -LiteralPath "$restored/$key" -Algorithm SHA256).Hash -ne $manifest[$key]) { throw "Recovery mismatch $key" }
    }
    $hash=(Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    Write-UTF8Text ($zip+'.sha256') ($hash+'  '+$tag+'.zip'+[char]10)
    Set-TemporaryGodotProfile "$work/profile"
    foreach ($test in 'verify','arcade','saved_vfx','save_safety','tech','hero_motion') {
        & $Engine --headless --path $restored --script "res://tests/$test.gd" --quit-after 1000 *> "$work/$test.log"
        if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath "$work/$test.log" -Pattern 'SCRIPT ERROR|^ERROR:|^FAIL ' -Quiet) -or !(Select-String -LiteralPath "$work/$test.log" -Pattern '[1-9][0-9]* checks, 0 failures' -Quiet)) {
            throw "Recovered project failed $test. See $work/$test.log"
        }
        Get-Content "$work/$test.log" | Select-String 'checks, 0 failures' | ForEach-Object { $_.Line }
    }
    Write-Host "Verified $($manifest.Count) files and 6 suites in $restored"
    Write-Host "ZIP $zip"
} finally {
    $env:APPDATA=$oldData
    $env:LOCALAPPDATA=$oldLocal
}
