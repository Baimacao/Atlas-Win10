# Companion of delete-windows-specific-files.psd1: removes the AtlasDesktop
# launchers that only apply to another Windows version.
#
# Windows 11 has features Windows 10 lacks, such as Snap Layouts, Gallery, Home and
# Dynamic Lighting. Windows 10 has ones Windows 11 lacks, such as the Alt-Tab and This
# PC folder flyouts, and the Open-Shell Start Menu launchers, which are Windows 11's
# alone. A build of 22000 or newer is Windows 11.
$ErrorActionPreference = 'Stop'

$windowsBuild = 0
try {
    $versionKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $windowsBuild = [int](Get-ItemProperty -Path $versionKey -Name CurrentBuildNumber -ErrorAction Stop).CurrentBuildNumber
}
catch {
    # Without the build number nothing is known to be version-specific.
    return
}

$windows11Only = @(
    '3. General Configuration\Background Apps'
    '3. General Configuration\Timer Resolution'
    '3. General Configuration\AI Features\Recall'
    '4. Interface Tweaks\File Explorer Customization\Compact View'
    '4. Interface Tweaks\File Explorer Customization\Gallery'
    '4. Interface Tweaks\File Explorer Customization\Home'
    '4. Interface Tweaks\Context Menus\Windows 11'
    '4. Interface Tweaks\Snap Layouts'
)
$windows10Only = @(
    '4. Interface Tweaks\File Explorer Customization\Folders in This PC'
    '4. Interface Tweaks\File Explorer Customization\Quick Access'
    '4. Interface Tweaks\Old Flyouts'
    '4. Interface Tweaks\Alt-Tab'
)

$atlasDesktopRoot = Join-Path -Path ([Environment]::GetFolderPath('Windows')) -ChildPath 'AtlasDesktop'
if (-not (Test-Path -LiteralPath $atlasDesktopRoot -PathType Container)) {
    return
}
$resolvedRoot = (Resolve-Path -LiteralPath $atlasDesktopRoot).ProviderPath.TrimEnd('\')

$isWindows11 = $windowsBuild -ge 22000
$stale = if ($isWindows11) { $windows10Only } else { $windows11Only }
foreach ($relative in $stale) {
    $target = Join-Path -Path $resolvedRoot -ChildPath $relative
    if (-not (Test-Path -LiteralPath $target)) { continue }
    $resolvedTarget = (Resolve-Path -LiteralPath $target).ProviderPath.TrimEnd('\')
    if (-not $resolvedTarget.StartsWith($resolvedRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to remove version-specific files from unexpected path '$resolvedTarget'."
    }
    Remove-Item -LiteralPath $resolvedTarget -Force -Recurse -ErrorAction Stop
}

# The Open-Shell launchers are Windows 11's alone, so Windows 10 drops them too.
if (-not $isWindows11) {
    $startMenu = Join-Path -Path $resolvedRoot -ChildPath '4. Interface Tweaks\Start Menu'
    if (Test-Path -LiteralPath $startMenu -PathType Container) {
        $resolvedStartMenu = (Resolve-Path -LiteralPath $startMenu).ProviderPath.TrimEnd('\')
        if (-not $resolvedStartMenu.StartsWith($resolvedRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove version-specific files from unexpected path '$resolvedStartMenu'."
        }
        Get-ChildItem -LiteralPath $resolvedStartMenu -Filter '*Open-Shell*' -Force -ErrorAction Stop |
            ForEach-Object {
                Remove-Item -LiteralPath $_.FullName -Force -Recurse -ErrorAction Stop
            }
    }
}
