# Runs the app on Android (Windows).   run-android.bat
# Uses a connected phone or a running emulator; if there is none,
# starts the first Android emulator (create one in Android Studio > Device Manager).
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Host 'Flutter was not found. Install it: https://docs.flutter.dev/get-started/install'
  exit 1
}

function Get-AndroidDevice {
  $devices = ((flutter devices --machine 2>$null) -join "`n") | ConvertFrom-Json
  ($devices | Where-Object { $_.targetPlatform -like 'android*' } | Select-Object -First 1).id
}

flutter pub get
$android = Get-AndroidDevice
if (-not $android) {
  # Lines look like: "Pixel_9 • Pixel 9 • Google • android"
  $line = flutter emulators 2>$null | Where-Object { $_ -match '\s+android\s*$' } | Select-Object -First 1
  if (-not $line) {
    Write-Host 'No Android phone or emulator found. Create an emulator in Android Studio > Device Manager.'
    exit 1
  }
  $emulator = ($line -split [char]0x2022)[0].Trim()
  Write-Host "== Starting the Android emulator: $emulator (this can take a minute)"
  flutter emulators --launch $emulator | Out-Null
  for ($i = 0; $i -lt 90 -and -not $android; $i++) {
    Start-Sleep -Seconds 2
    $android = Get-AndroidDevice
  }
  if (-not $android) { Write-Host 'The emulator did not start in time. Run the command again.'; exit 1 }
}
Write-Host "== Running on Android: $android"
flutter run -d $android
