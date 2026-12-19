param([string]$Root = (Split-Path $PSScriptRoot -Parent))

$ErrorActionPreference = 'Stop'
$rootPath = (Resolve-Path -LiteralPath $Root).Path
$readme = [IO.File]::ReadAllText((Join-Path $rootPath 'README.md'))
$targets = @()
$targets += [regex]::Matches($readme, '(?:src|href)\s*=\s*["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value }
$targets += [regex]::Matches($readme, '\[[^\]]*\]\(([^\s)]+)\)') | ForEach-Object { $_.Groups[1].Value }
$checked = 0
foreach ($target in ($targets | Sort-Object -Unique)) {
    if ($target -match '^[a-zA-Z][a-zA-Z0-9+.-]*:|^#|^//') { continue }
    $relative = ($target -split '[?#]', 2)[0]
    if (-not $relative) { continue }
    $fullPath = [IO.Path]::GetFullPath((Join-Path $rootPath $relative))
    $relativeToRoot = [IO.Path]::GetRelativePath($rootPath, $fullPath)
    if ($relativeToRoot -eq '..' -or $relativeToRoot -match '^\.\.[/\\]' -or [IO.Path]::IsPathRooted($relativeToRoot)) {
        throw "Link points outside repository: $target"
    }
    if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { throw "Missing local file: $target" }
    $checked++
}
if ($checked -eq 0) { throw 'README has no local assets to validate.' }

$bannerPath = Join-Path $rootPath 'assets/header.svg'
$document = [System.Xml.XmlDocument]::new()
$document.XmlResolver = $null
$document.Load($bannerPath)
if ($document.DocumentElement.LocalName -ne 'svg' -or $document.DocumentElement.NamespaceURI -ne 'http://www.w3.org/2000/svg') {
    throw 'Header must be an SVG document.'
}
if (-not $document.DocumentElement.GetAttribute('viewBox')) { throw 'Header needs a viewBox.' }
if (-not $document.SelectSingleNode('/*[local-name()="svg"]/*[local-name()="title"]')) { throw 'Header needs an accessible title.' }
Write-Output "Profile validation passed: $checked local file(s), valid SVG header."
