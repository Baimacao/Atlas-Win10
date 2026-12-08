<#
.SYNOPSIS
    Regenerates windows-releases.json, the catalog of published Windows 10 and Windows 11
    releases that Atlas checks Windows builds against.
.DESCRIPTION
    Reads the Markdown source of Microsoft's release information pages and writes, for
    each build, its General Availability versions with their dates and KB articles, then,
    apart from them, the hotpatches the Windows 11 hotpatch calendar lists. Each product
    is published on its own page, so each one records its own source commit, SHA-256 and
    update time. Review the catalog diff before publishing it;
    docs/windows-release-policy.md has the steps.
.PARAMETER MarkdownPath
    A saved copy of the Markdown source, one for each product the builds cover. Name each
    file after the product, such as windows11-release-information.md, so the right page is
    read for the right build.
.PARAMETER Refresh
    Downloads each product's Markdown source from Microsoft Learn instead.
.PARAMETER AsOfDate
    Leaves out versions made available after this date. Defaults to today (UTC).
.PARAMETER Build
    The Windows builds to include.
.PARAMETER OutputPath
    The catalog to write. Defaults to Scripts\Compatibility\windows-releases.json in the
    Atlas package.
.NOTES
    Exit codes: 0 the catalog was written, 1 the source could not be read or parsed.
#>
[CmdletBinding(DefaultParameterSetName = 'File')]
param(
    # One saved page per product, keyed by product name, such as
    # @{ 'Windows 11' = 'windows11.md'; 'Windows 10' = 'windows10.md' }.
    [Parameter(Mandatory, ParameterSetName = 'File')][hashtable]$MarkdownPath,
    [Parameter(Mandatory, ParameterSetName = 'Refresh')][switch]$Refresh,
    [datetime]$AsOfDate = [datetime]::UtcNow.Date,
    [int[]]$Build,
    [string]$OutputPath = (Join-Path $PSScriptRoot '../../package/Executables/AtlasModules/Scripts/Compatibility/windows-releases.json')
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../../package/Executables/AtlasModules/Scripts/Compatibility/Windows-Release.ps1')
# The default names every build Atlas supports, which only the dot-sourced policy
# script knows about, so it's resolved here rather than in the parameter block.
if (-not $Build) { $Build = Get-AtlasWindowsSupportedBuild }
$builds = @($Build | Sort-Object -Unique)
if (-not $builds.Count) { throw 'No Windows builds were given to catalogue.' }
# Each product is published on its own page, so each one is read from its own source and
# records that source's commit, hash and update time.
$products = @($builds |
    ForEach-Object { Get-AtlasWindowsProductForBuild -Build $_ } |
    Sort-Object -Property Product -Unique)
$unknown = @($builds | Where-Object { -not (Get-AtlasWindowsProductForBuild -Build $_) })
if ($unknown.Count) { throw "Atlas doesn't support these Windows builds: $($unknown -join ', ')." }
$sources = [ordered]@{}
$releases = @()
$hotpatches = @()
$supportedReleases = @()
foreach ($product in $products) {
    $productBuilds = @($product.Releases | Where-Object { $builds -contains $_.Build } | ForEach-Object { $_.Build })
    $markdown = if ($Refresh) {
        Get-AtlasWindowsReleaseMarkdown -Uri ([uri]$product.Url)
    } else {
        $path = $MarkdownPath[$product.Product]
        if (-not $path) { throw "No saved Markdown source was given for $($product.Product)." }
        [IO.File]::ReadAllText((Resolve-Path -LiteralPath $path).Path)
    }
    # Microsoft's Markdown carries its update time; a git commit id is only present
    # when the page was served from a repository checkout, so it's optional. The
    # SHA-256 of the exact bytes is what the catalog is verified against.
    $updated = [regex]::Match($markdown, '(?m)^updated_at: ([^\r\n]+)').Groups[1].Value.Trim()
    if (-not $updated) { throw "The update time is missing from $($product.Product)'s page; review the source format." }
    $commit = [regex]::Match($markdown, '(?m)^git_commit_id: ([0-9a-f]{40})\s*$').Groups[1].Value
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($markdown)))).Replace('-', '') }
    finally { $sha.Dispose() }
    $source = [ordered]@{
        url = $product.Url
        sha256 = $hash
        updatedAt = $updated
    }
    if ($commit) { $source['commit'] = $commit }
    $sources[$product.Product] = $source
    $releases += @(foreach ($buildNumber in $productBuilds) { ConvertFrom-AtlasWindowsReleaseMarkdown -Markdown $markdown -AsOfDate $AsOfDate -Build $buildNumber })
    $hotpatches += @(foreach ($buildNumber in $productBuilds) { ConvertFrom-AtlasWindowsHotpatchMarkdown -Markdown $markdown -AsOfDate $AsOfDate -Build $buildNumber })
    $supportedReleases += @(foreach ($buildNumber in $productBuilds) {
        [ordered]@{ release = Get-AtlasWindowsReleaseName -Build $buildNumber; build = $buildNumber; product = $product.Product }
    })
}
$listed = @($releases | ForEach-Object { $_.version })
$both = @($hotpatches | Where-Object { $listed -contains $_.version } | ForEach-Object { $_.version })
if ($both.Count) { throw "Versions listed both as releases and as hotpatches need review: $($both -join ', ')" }
$catalog = [ordered]@{
    schemaVersion = 3
    products = @(foreach ($product in $products) { $product.Product })
    supportedReleases = $supportedReleases
    sources = $sources
    asOfDate = $AsOfDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
    releases = $releases
    hotpatches = $hotpatches
}
$text = ($catalog | ConvertTo-Json -Depth 5).Replace("`r`n", "`n") + "`n"
[IO.File]::WriteAllText([IO.Path]::GetFullPath($OutputPath), $text, [Text.UTF8Encoding]::new($false))
Write-Output "Wrote $($releases.Count) published versions and $($hotpatches.Count) hotpatches for $($products.Count) product(s) and builds $($builds -join ', '). Review the catalog diff before publishing."
