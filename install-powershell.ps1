# PowerShell-specific installer support; shly.cmd itself needs no PowerShell.
param(
    [string]$DocumentsDirectory = [Environment]::GetFolderPath('MyDocuments')
)

$ErrorActionPreference = 'Stop'
if (-not $DocumentsDirectory) { throw 'Cannot locate the user Documents directory.' }
$hook = 'if (($env:Path -split [IO.Path]::PathSeparator) -notcontains (Join-Path $env:LOCALAPPDATA shly)) { $env:Path = (Join-Path $env:LOCALAPPDATA shly) + [IO.Path]::PathSeparator + $env:Path } # shly-managed-path'

foreach ($edition in 'WindowsPowerShell', 'PowerShell') {
    $directory = Join-Path $DocumentsDirectory $edition
    $profilePath = Join-Path $directory 'profile.ps1'
    $content = ''
    $encoding = New-Object Text.UTF8Encoding($false, $true)
    if ([IO.File]::Exists($profilePath)) {
        # Detect UTF-8/UTF-16 BOMs; retain legacy Windows ANSI profiles as well.
        $reader = New-Object IO.StreamReader($profilePath, $encoding, $true)
        try {
            $content = $reader.ReadToEnd()
            $encoding = $reader.CurrentEncoding
        } catch [Text.DecoderFallbackException] {
            $encoding = [Text.Encoding]::Default
            $content = [IO.File]::ReadAllText($profilePath, $encoding)
        } finally {
            $reader.Dispose()
        }
        if ($content.Contains('# shly-managed-path')) { continue }
        $backup = $profilePath + '.shly.bak'
        if (-not [IO.File]::Exists($backup)) {
            [IO.File]::Copy($profilePath, $backup)
        }
    }
    [IO.Directory]::CreateDirectory($directory) | Out-Null
    $separator = ''
    if ($content.Length -gt 0 -and -not $content.EndsWith("`n")) { $separator = "`r`n" }
    [IO.File]::WriteAllText($profilePath, $content + $separator + $hook + "`r`n", $encoding)
    Write-Output "Added shly startup hook to $profilePath"
}
