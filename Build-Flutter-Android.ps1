$ErrorActionPreference = 'Stop'
$taskProjectRoot = $PSScriptRoot
$taskArchive = Join-Path $taskProjectRoot 'StudySpot-Flutter-source.zip'
if (!(Test-Path -LiteralPath (Join-Path $taskProjectRoot 'mobile_flutter/android/app/src/main/java/app/studyspot/map/MainActivity.java'))) {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $taskZipReader = [IO.Compression.ZipFile]::OpenRead($taskArchive)
  try {
    foreach ($taskEntry in $taskZipReader.Entries) {
      $taskRelative = $taskEntry.FullName.Replace('\','/')
      if (!$taskRelative.StartsWith('mobile_flutter/')) { continue }
      if ($taskRelative.EndsWith('/')) { continue }
      $taskDestination = [IO.Path]::GetFullPath((Join-Path $taskProjectRoot $taskRelative))
      $taskAllowedRoot = [IO.Path]::GetFullPath((Join-Path $taskProjectRoot 'mobile_flutter')) + [IO.Path]::DirectorySeparatorChar
      if (!$taskDestination.StartsWith($taskAllowedRoot,[StringComparison]::OrdinalIgnoreCase)) { throw 'Unexpected archive path.' }
      if (Test-Path -LiteralPath $taskDestination) { continue }
      [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($taskDestination)) | Out-Null
      [IO.Compression.ZipFileExtensions]::ExtractToFile($taskEntry,$taskDestination,$false)
    }
  } finally { $taskZipReader.Dispose() }
}
Push-Location (Join-Path $taskProjectRoot 'mobile_flutter')
try {
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency installation failed.' }
  flutter build apk --release
  if ($LASTEXITCODE -ne 0) { throw 'Android APK build failed.' }
} finally { Pop-Location }
