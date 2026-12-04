param(
    [Parameter(Mandatory)]
    [string]$Godot,
    [string]$Keystore = 'D:/KEYSTORE/abacagah.jks',
    [string]$Alias = 'abacagah',
    [switch]$DebugOnly
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'game'
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$android = Join-Path $project 'android'
New-Item -ItemType Directory -Force -Path $android | Out-Null
New-Item -ItemType File -Force -Path (Join-Path $android '.gdignore') | Out-Null
$generatedResources = Join-Path $android 'build/res'
if (Test-Path -LiteralPath $generatedResources) {
    Get-ChildItem -LiteralPath $generatedResources -Filter '*.import' -File -Recurse |
        ForEach-Object { Remove-Item -LiteralPath $_.FullName }
}
& $Godot --headless --path $project --editor --quit
if ($LASTEXITCODE -ne 0) { throw 'Godot tidak berhasil mengimpor proyek.' }
& $Godot --headless --path $project --export-debug 'APK Debug' (Join-Path $dist 'Abacagah-v1.0.3-debug.apk')
if ($LASTEXITCODE -ne 0) { throw 'Ekspor APK debug gagal.' }
if ($DebugOnly) { exit 0 }

if (!(Test-Path -LiteralPath (Join-Path $project 'android/build/gradlew.bat'))) {
    $templates = Join-Path $env:APPDATA 'Godot/export_templates/4.7.2.stable/android_source.zip'
    if (!(Test-Path -LiteralPath $templates)) { throw 'Pasang template ekspor Godot 4.7.2.' }
    $build = Join-Path $project 'android/build'
    New-Item -ItemType Directory -Force -Path $build | Out-Null
    Expand-Archive -LiteralPath $templates -DestinationPath $build -Force
    Set-Content -LiteralPath (Join-Path $project 'android/.build_version') -NoNewline -Value '4.7.2.stable'
}
if (!(Test-Path -LiteralPath $Keystore -PathType Leaf)) { throw 'File keystore rilis belum ditemukan.' }
$previousPath = $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH
$previousAlias = $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER
$previousPassword = $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
try {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = (Resolve-Path -LiteralPath $Keystore).Path
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $Alias
    if (!$previousPassword) {
        $secure = Read-Host 'Kata sandi keystore rilis' -AsSecureString
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [System.Net.NetworkCredential]::new('', $secure).Password
    }
    & $Godot --headless --path $project --export-release 'AAB Rilis' (Join-Path $dist 'Abacagah-v1.0.3.aab')
    if ($LASTEXITCODE -ne 0) { throw 'Ekspor AAB rilis gagal.' }
}
finally {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $previousPath
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $previousAlias
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $previousPassword
}
