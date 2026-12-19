#requires -Version 5.1
$ErrorActionPreference = 'Stop'
try {
    if (!(Get-Command ollama.exe -ErrorAction SilentlyContinue)) { throw 'Run My AI setup first, then reopen this launcher.' }
    if (!(Get-Command opencode -ErrorAction SilentlyContinue)) {
        Write-Host 'Install OpenCode from https://opencode.ai/docs/ then reopen this launcher.'
        Start-Process 'https://opencode.ai/docs/'
        exit 1
    }
    $workspace = Join-Path $env:USERPROFILE 'AI-Lab\FirstProject'
    New-Item -ItemType Directory -Force -Path $workspace | Out-Null
    $sample = Join-Path $workspace 'README.md'
    if (!(Test-Path $sample)) {
        Set-Content -LiteralPath $sample -Encoding UTF8 -Value '# First project','Create a simple personal learning tracker. Start by asking the agent to explain this file and propose a plan.'
    }
    Write-Host 'OpenCode can read files and run commands. A project folder is NOT a security sandbox.'
    Write-Host 'Use a local Ollama model that supports tools; small chat models may not work reliably.'
    Write-Host 'Review permissions and proposed commands. Do not approve access to secrets or unrelated files.'
    if ((Read-Host 'Type START to continue') -cne 'START') { exit 0 }
    $env:OLLAMA_HOST = '127.0.0.1:11434'
    Set-Location -LiteralPath $workspace
    ollama.exe launch opencode
    exit $LASTEXITCODE
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
