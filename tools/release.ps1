param(
    [string]$Engine,
    [string]$TemplateDir,
    [string]$WorkRoot,
    [string]$Destination,
    [switch]$SkipZip
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/godot-console.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$src=(Resolve-Path -LiteralPath "$PSScriptRoot/..").Path
$Engine=Resolve-GodotConsole $Engine
$version='1.0.0'
$tag='Tide-'+$version+'-win64'
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
if (!$TemplateDir) { $TemplateDir="$env:APPDATA/Godot/export_templates/4.8.stable" }
if (!(Test-Path -LiteralPath "$TemplateDir/windows_release_x86_64.exe")) { throw 'Set -TemplateDir to the Godot 4.8 Windows template folder.' }
$TemplateDir=(Resolve-Path -LiteralPath $TemplateDir).Path.Replace('\','/')
if (!$WorkRoot) { $WorkRoot=Join-Path $env:TEMP 'TideBuild' }
if (!$Destination) { $Destination=Join-Path (Split-Path $src -Parent) 'FrameLab-Releases' }
$work=[IO.Path]::GetFullPath("$WorkRoot/$stamp")
$stage="$work/project"
$release=[IO.Path]::GetFullPath("$Destination/$tag-$stamp")
$game="$release/$tag"
$exe="$game/潮汐对决.exe"
$pck="$game/潮汐对决.pck"
$oldData=$env:APPDATA
$oldLocal=$env:LOCALAPPDATA
function Invoke-ExportStep {
    param([string]$Name,[string[]]$Options)
    $log="$work/$Name.log"
    & $Engine @Options *> $log
    if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|(^|\s)ERROR:|^FAIL ' -Quiet)) {
        Get-Content -LiteralPath $log -Tail 35
        throw "Failed $Name, see $log"
    }
    Write-Host "$Name OK"
}
try {
    New-Item -ItemType Directory -Path $work,$stage,$game | Out-Null
    Write-Host "Build logs $work"
    Set-TemporaryGodotProfile "$work/profile"
    # Only runtime files in a new staging tree. Build artifacts and personal
    # configs are never used as export inputs, even on a dirty checkout.
    foreach ($folder in 'art','art/hero','art/motion_v2','battle','battle/audio','fonts') {
        New-Item -ItemType Directory -Path "$stage/$folder" | Out-Null
    }
    foreach ($pattern in '*.gd','main.tscn','project.godot','icon.png','art/*.png','art/hero/*.png','art/motion_v2/*.png','battle/*.gd','battle/*.gdshader','battle/audio/*.wav','fonts/NotoSansCJKsc-Regular.otf') {
        foreach ($f in Get-ChildItem -Path "$src/$pattern" -File) {
            Copy-Item -LiteralPath $f.FullName -Destination ($stage+$f.FullName.Substring($src.Length))
        }
    }
    foreach ($sourceFile in (Get-ChildItem -LiteralPath "$src/art" -Recurse -File -Filter '*.png')) {
        if (!(Test-Path -LiteralPath ($stage+$sourceFile.FullName.Substring($src.Length)))) {
            throw "Unstaged image $($sourceFile.FullName)"
        }
    }
    $nl=[char]10
    $defaults='[meta]','version=1','','[choices]','tail=1','tide=1','geyser=0','charge=0','throw=1','finisher=0',''
    Write-UTF8Text "$stage/vfx_choices.cfg" ($defaults -join $nl)
    $preset=Get-Content -LiteralPath "$src/export_presets.cfg" -Raw -Encoding UTF8
    $preset+=$nl+'custom_template/release="'+$TemplateDir+'/windows_release_x86_64.exe"'+$nl
    if (Test-Path -LiteralPath "$TemplateDir/windows_debug_x86_64.exe") {
        $preset+='custom_template/debug="'+$TemplateDir+'/windows_debug_x86_64.exe"'+$nl
    }
    Write-UTF8Text "$stage/export_presets.cfg" $preset
    $manifest=foreach ($f in Get-ChildItem -LiteralPath $stage -File -Recurse) {
        if ($f.Extension -in '.png','.wav','.otf') {
            Write-UTF8Text ($f.FullName+'.import') ('[remap]'+$nl+$nl+'importer="keep"'+$nl)
        } elseif ($f.Name -ne 'vfx_choices.cfg') { continue }
        $id=$f.FullName.Substring($stage.Length+1).Replace('\','/')
        $id+'|'+(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    }
    Write-UTF8Text "$work/resources.txt" ($manifest -join $nl)
    $base=@('--headless','--path',$stage)
    Invoke-ExportStep 'import' ($base+@('--import'))
    Invoke-ExportStep 'anchors' ($base+@('--script',"$src/tools/bake_anchors.gd",'--','--verify'))
    Invoke-ExportStep 'credits' ($base+@('--script',"$src/tools/engine_credits.gd",'--',"$game/Godot-LICENSES.txt"))
    Invoke-ExportStep 'export' ($base+@('--export-release','Windows Desktop',$exe))
    if (!(Test-Path -LiteralPath $exe) -or !(Test-Path -LiteralPath $pck)) { throw 'EXE or PCK missing' }
    Set-TemporaryGodotProfile "$work/test"
    Invoke-ExportStep 'assets' @('--headless','--main-pack',$pck,'--script',"$src/tools/package_check.gd",'--',"$work/resources.txt")
    if (!(Select-String -LiteralPath "$work/assets.log" -Pattern '^PACKAGE [0-9]+ checks, 0 failures' -Quiet)) { throw 'Missing package check result' }
    Get-Content "$work/assets.log" -Tail 3
    foreach ($mode in 'home','practice','menu','versus','vfx','ocean') {
        $log="$work/exe-$mode.log"
        $job=Start-Process -FilePath $exe -WorkingDirectory $game -ArgumentList ("--headless --quit-after 8 --log-file ""$log"" -- --"+$mode) -WindowStyle Hidden -PassThru
        $null=$job.Handle
        if (!$job.WaitForExit(30000)) { $job.Kill(); throw "Smoke test timed out $mode" }
        if ($job.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|missing|缺失|不符' -Quiet)) { throw "Smoke test failed $mode. See $log" }
    }
    Copy-Item -LiteralPath "$src/fonts/Noto-OFL.txt" -Destination $game
    $readme=Get-Content -LiteralPath "$src/tools/开始游戏.txt" -Raw -Encoding UTF8
    [IO.File]::WriteAllText("$game/开始游戏.txt",$readme,[Text.UTF8Encoding]::new($true))
    if (!$SkipZip) {
        $zip="$release/$tag.zip"
        [IO.Compression.ZipFile]::CreateFromDirectory($game,$zip,[IO.Compression.CompressionLevel]::Optimal,$true,[Text.Encoding]::UTF8)
        $hash=(Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        Write-UTF8Text ($zip+'.sha256') ($hash+'  '+$tag+'.zip'+$nl)
        Write-Host "ZIP $zip"
    }
    Write-Host "EXE $exe"
} finally {
    $env:APPDATA=$oldData
    $env:LOCALAPPDATA=$oldLocal
}
