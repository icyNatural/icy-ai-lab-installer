#requires -Version 5.1
$ErrorActionPreference = 'Stop'
function Install-LabDependency($Id) {
    if (!(Get-Command winget.exe -ErrorAction SilentlyContinue)) { throw "Install Windows App Installer (winget) and retry." }
    Write-Host "Installing $Id. Review any Windows prompts."
    winget.exe install --id $Id --exact --source winget
    if ($LASTEXITCODE -ne 0) { throw "Could not install $Id. Install it manually and reopen My AI." }
    $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') + ';' + $env:Path
}
function Get-LabModels {
    try { return Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/tags' -TimeoutSec 3 -MaximumRedirection 0 }
    catch { return $null }
}
Write-Host "My AI | Local chat. Setup downloads missing Node.js LTS and Ollama, plus a model if needed."
if (!(Get-Command node.exe -ErrorAction SilentlyContinue)) { Install-LabDependency 'OpenJS.NodeJS.LTS' }
if ([int](node.exe -p "process.versions.node.split('.')[0]") -lt 22) { throw 'Update Node.js to 22 or newer.' }
if (!(Get-Command ollama.exe -ErrorAction SilentlyContinue)) { Install-LabDependency 'Ollama.Ollama' }
$env:OLLAMA_HOST = '127.0.0.1:11434'
$models = Get-LabModels
if (!$models) {
    $env:OLLAMA_NO_CLOUD = '1'
    Start-Process ollama.exe -ArgumentList 'serve' -WindowStyle Hidden
    for ($i=0; $i -lt 25 -and !$models; $i++) {
        Start-Sleep -Seconds 1
        $models = Get-LabModels
    }
}
if (!$models) { throw 'Open Ollama and try again.' }
if (!($models.models | Where-Object { !$_.remote_host -and $_.name -notmatch 'embed|cloud|bert|rerank' })) {
    $ram = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory
    $model = if ($ram -lt 12GB) { 'llama3.2:3b' } else { 'qwen3.5:4b' }
    $modelRoot = if ($env:OLLAMA_MODELS) { $env:OLLAMA_MODELS } else { Join-Path $env:USERPROFILE '.ollama\models' }
    $root = [IO.Path]::GetPathRoot([IO.Path]::GetFullPath($modelRoot))
    $drive = New-Object System.IO.DriveInfo -ArgumentList $root
    if ($drive.AvailableFreeSpace -lt 6GB) { throw 'Free at least 6 GB on the model drive, then retry.' }
    Write-Host "Downloading $model once. Allow several GB of free space."
    ollama.exe pull $model
    if ($LASTEXITCODE -ne 0) { throw 'Model download interrupted. Check internet and disk space, then retry.' }
}
$folder = Join-Path $env:LOCALAPPDATA 'IcyAILab\Personal'
New-Item -Type Directory -Force -Path $folder | Out-Null
if ($folder -ne $PSScriptRoot) {
    foreach ($file in 'agent.mjs','home.html','My-AI.ps1') {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $folder -Force
    }
    $shell = New-Object -ComObject WScript.Shell
    foreach ($place in 'Desktop','Programs') {
        $link = $shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath($place)) 'ICY My AI.lnk'))
        $link.TargetPath = "$PSHOME\powershell.exe"
        $link.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $folder + '\My-AI.ps1"'
        $link.WorkingDirectory = $folder
        $link.Save()
    }
}
node.exe (Join-Path $folder 'agent.mjs')
exit $LASTEXITCODE
