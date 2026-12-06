$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot '..\install-powershell.ps1'
$sandbox = Join-Path $PSScriptRoot ('powershell-profile.' + [Guid]::NewGuid().ToString('N'))
$savedPath = $env:Path
try {
    $original = '# Existing profile content: ' + [char]0xE9
    $encodings = @([Text.Encoding]::UTF8, [Text.Encoding]::Unicode)
    $editions = @('WindowsPowerShell', 'PowerShell')
    for ($i = 0; $i -lt $editions.Count; $i++) {
        $directory = Join-Path $sandbox $editions[$i]
        [IO.Directory]::CreateDirectory($directory) | Out-Null
        [IO.File]::WriteAllText((Join-Path $directory 'profile.ps1'), $original, $encodings[$i])
    }
    & $installer -DocumentsDirectory $sandbox
    $firstHashes = @{}
    foreach ($edition in $editions) {
        $profilePath = Join-Path $sandbox "$edition\profile.ps1"
        $backup = $profilePath + '.shly.bak'
        $bytes = [IO.File]::ReadAllBytes($profilePath)
        $originalBytes = [IO.File]::ReadAllBytes($backup)
        for ($i = 0; $i -lt $originalBytes.Length; $i++) {
            if ($bytes[$i] -ne $originalBytes[$i]) { throw 'Existing profile bytes changed.' }
        }
        $firstHashes[$edition] = (Get-FileHash -LiteralPath $profilePath).Hash
        $env:Path = $env:SystemRoot
        . $profilePath
        $shlyDirectory = Join-Path $env:LOCALAPPDATA shly
        if (($env:Path -split ';') -notcontains $shlyDirectory) { throw 'Hook did not add shly to PATH.' }
        $pathAfter = $env:Path
        . $profilePath
        if ($env:Path -cne $pathAfter) { throw 'Hook duplicated the PATH entry.' }
    }
    & $installer -DocumentsDirectory $sandbox
    foreach ($edition in $editions) {
        $profilePath = Join-Path $sandbox "$edition\profile.ps1"
        if ((Get-FileHash -LiteralPath $profilePath).Hash -ne $firstHashes[$edition]) {
            throw 'Reinstall modified an existing hook.'
        }
    }
    # Also exercise creation of missing profile directories/files.
    & $installer -DocumentsDirectory (Join-Path $sandbox 'new-user')
    foreach ($edition in $editions) {
        if (-not (Test-Path -LiteralPath (Join-Path $sandbox "new-user\$edition\profile.ps1"))) {
            throw 'New profile was not created.'
        }
    }
    Write-Output 'PowerShell profile tests passed.'
} finally {
    $env:Path = $savedPath
    # Only remove the freshly generated fixture directory beneath this test.
    if ([IO.Path]::GetDirectoryName($sandbox) -ne $PSScriptRoot) { throw 'Unexpected cleanup path.' }
    if (Test-Path -LiteralPath $sandbox) { Remove-Item -LiteralPath $sandbox -Recurse -Force }
}
