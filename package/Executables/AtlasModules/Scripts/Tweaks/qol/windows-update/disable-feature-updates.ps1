# Pins Windows Update to the installed release, so it offers no feature update.
# Atlas Manager moves Windows between releases by retargeting this pin.
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', '..', 'Preparation', 'WindowsTransition.ps1'))

# Both Windows 10 and Windows 11 are supported, so the caption is only used to refuse
# something that isn't Windows at all. The build number is what says which release the
# pin has to name, and DisplayVersion below is read from the same key.
$currentVersion = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
$build = [int]$currentVersion.CurrentBuildNumber
$os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
# A build below 10240 is no Windows Atlas supports; the caption is checked too, so a
# machine whose version key was copied from another install is refused rather than
# pinned to a release it isn't running.
if ($build -lt 10240 -or $os.Caption -notmatch 'Windows\s+1[01]\b') {
    throw "Refusing to pin the feature-update target: build $build with OS caption '$($os.Caption)' is not a Windows release Atlas supports."
}

if ([string]::IsNullOrWhiteSpace($currentVersion.DisplayVersion)) {
    throw 'Windows DisplayVersion was empty; cannot set TargetReleaseVersionInfo.'
}

Set-AtlasFeatureUpdateTarget -Release $currentVersion.DisplayVersion
