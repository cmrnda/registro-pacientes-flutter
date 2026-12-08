$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter 3.35+ must be installed and added to PATH.'
}
function Invoke-Flutter {
    param([string[]]$Arguments)
    & flutter @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Flutter failed: $($Arguments -join ' ')" }
}
function Write-Utf8([string]$Path, [string]$Content) {
    [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
}
if (-not (Test-Path 'android/gradlew.bat')) {
    $temp = Join-Path ([System.IO.Path]::GetTempPath()) ('registro_pacientes_' + [guid]::NewGuid().ToString('N'))
    try {
        Invoke-Flutter @('create', '--no-pub', '--empty', '--platforms=android', '--org', 'bo.edu.umsa', '--project-name', 'registro_pacientes', $temp)
        if (Test-Path 'android') { throw 'Incomplete android directory exists. Rename it before retrying.' }
        Copy-Item (Join-Path $temp 'android') -Destination $PSScriptRoot -Recurse
        Copy-Item (Join-Path $temp '.metadata') -Destination $PSScriptRoot
    } finally {
        if (Test-Path $temp) { Remove-Item $temp -Recurse -Force }
    }
}
$manifest = Join-Path $PSScriptRoot 'android/app/src/main/AndroidManifest.xml'
$m = [System.IO.File]::ReadAllText($manifest)
$m = $m.Replace('android:label="registro_pacientes"', 'android:label="Registro de pacientes"')
if ($m -notmatch 'android:allowBackup=') {
    $m = $m.Replace('<application', '<application android:allowBackup="false" android:fullBackupContent="false"')
}
Write-Utf8 $manifest $m
$gradle = Join-Path $PSScriptRoot 'android/app/build.gradle.kts'
if (-not (Test-Path $gradle)) { throw 'Expected Kotlin Gradle template from Flutter 3.35+.' }
$g = [System.IO.File]::ReadAllText($gradle)
$g = $g.Replace('minSdk = flutter.minSdkVersion', 'minSdk = maxOf(flutter.minSdkVersion, 23)')
if ($g -notmatch 'proguard-rules\.pro') {
    $g = $g.Replace('release {', 'release {' + "`n            proguardFiles(getDefaultProguardFile(`"proguard-android-optimize.txt`"), `"proguard-rules.pro`")")
}
Write-Utf8 $gradle $g
$rules = Join-Path $PSScriptRoot 'android/app/proguard-rules.pro'
if (-not (Test-Path $rules)) { Write-Utf8 $rules "-keep class net.sqlcipher.** { *; }`n-keep class net.zetetic.database.sqlcipher.** { *; }`n" }
Invoke-Flutter @('pub', 'get')
& dart format lib
if ($LASTEXITCODE -ne 0) { throw 'Dart formatting failed.' }
Invoke-Flutter @('analyze')
Invoke-Flutter @('build', 'apk', '--release')
$apk = Join-Path $PSScriptRoot 'build/app/outputs/flutter-apk/app-release.apk'
if (-not (Test-Path $apk)) { throw 'APK was not generated.' }
Write-Host "APK: $apk"
