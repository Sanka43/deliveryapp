param (
    [string]$app = "mnd_customer"
)

# 1. Start Pixel 10a emulator if not already running
$emuProc = Get-Process -Name "qemu-system-x86_64" -ErrorAction SilentlyContinue
if (-not $emuProc) {
    Write-Host ">>> Starting Pixel 10a Emulator..." -ForegroundColor Cyan
    Start-Process emulator -ArgumentList "-avd Pixel_10a -gpu swiftshader -no-snapshot-load -dns-server 8.8.8.8"
    
    Write-Host ">>> Waiting for emulator to boot up..." -ForegroundColor Yellow
    & adb wait-for-device
    
    while ((& adb shell getprop sys.boot_completed).Trim() -ne "1") {
        Start-Sleep -Seconds 2
    }
    Write-Host ">>> Emulator is Online & Ready!" -ForegroundColor Green
} else {
    Write-Host ">>> Emulator is already running!" -ForegroundColor Green
}

# 2. Run Flutter app with interactive Hot Reload / Hot Restart
$appPath = Join-Path $PSScriptRoot $app
if (Test-Path $appPath) {
    Set-Location $appPath
    Write-Host "`n>>> Running $app on Pixel 10a..." -ForegroundColor Cyan
    Write-Host ">>> [r] Hot Reload  |  [R] Hot Restart  |  [q] Quit`n" -ForegroundColor Magenta
    
    if (Test-Path "$appPath\dart_defines.json") {
        flutter run --dart-define-from-file=dart_defines.json -d emulator-5554
    } else {
        flutter run -d emulator-5554
    }
} else {
    Write-Host "Error: Folder '$app' not found in $PSScriptRoot" -ForegroundColor Red
}
