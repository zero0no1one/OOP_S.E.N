$ErrorActionPreference = 'Stop'
$taskProjectRoot = $PSScriptRoot
$taskArchive = Join-Path $taskProjectRoot 'StudySpot-Flutter-source.zip'
if (Test-Path -LiteralPath $taskArchive) {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $taskZipReader = [IO.Compression.ZipFile]::OpenRead($taskArchive)
  try {
    foreach ($taskEntry in $taskZipReader.Entries) {
      $taskRelative = $taskEntry.FullName.Replace('\','/')
      if (!$taskRelative.StartsWith('mobile_flutter/') -or $taskRelative.EndsWith('/')) { continue }
      $taskDestination = [IO.Path]::GetFullPath((Join-Path $taskProjectRoot $taskRelative))
      $taskAllowedRoot = [IO.Path]::GetFullPath((Join-Path $taskProjectRoot 'mobile_flutter')) + [IO.Path]::DirectorySeparatorChar
      if (!$taskDestination.StartsWith($taskAllowedRoot,[StringComparison]::OrdinalIgnoreCase)) { throw 'Unexpected archive path.' }
      $taskIsBranding = $taskRelative -match '^mobile_flutter/android/app/src/main/res/(mipmap-[^/]+/|drawable/launcher_foreground.xml|values/launcher_colors.xml|values[^/]*/styles.xml|drawable[^/]*/launch_background.xml)'
      if ((Test-Path -LiteralPath $taskDestination) -and !$taskIsBranding) { continue }
      [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($taskDestination)) | Out-Null
      [IO.Compression.ZipFileExtensions]::ExtractToFile($taskEntry,$taskDestination,$taskIsBranding)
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
