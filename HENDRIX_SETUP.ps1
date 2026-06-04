# Hendrix Engine — One-click setup script
# Run this once after cloning the repo to set up the Python environment.
# Right-click -> "Run with PowerShell"

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$hendrixDir = Join-Path $scriptDir "Hendrix Engine"
Set-Location $hendrixDir

Write-Host ""
Write-Host "=== Hendrix Engine Setup ===" -ForegroundColor Cyan
Write-Host ""

# ── 1. Check Python ───────────────────────────────────────────────────────────
Write-Host "Checking for Python..." -NoNewline
try {
    $pyVersion = python --version 2>&1
    Write-Host " found: $pyVersion" -ForegroundColor Green
} catch {
    Write-Host " NOT FOUND" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Python 3.11 or newer from:" -ForegroundColor Yellow
    Write-Host "  https://www.python.org/downloads/" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Make sure to check 'Add Python to PATH' during install." -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# ── 2. Create venv ────────────────────────────────────────────────────────────
if (Test-Path ".venv\Scripts\python.exe") {
    Write-Host "Virtual environment already exists, skipping creation." -ForegroundColor Green
} else {
    Write-Host "Creating virtual environment..." -ForegroundColor Cyan
    python -m venv .venv
    Write-Host "Done." -ForegroundColor Green
}

# ── 3. Install dependencies ───────────────────────────────────────────────────
Write-Host ""
Write-Host "Installing dependencies (this may take a few minutes on first run)..." -ForegroundColor Cyan
& ".venv\Scripts\pip.exe" install -r requirements.txt --quiet
Write-Host "Done." -ForegroundColor Green

# ── 4. Verify torch ───────────────────────────────────────────────────────────
Write-Host ""
Write-Host "Verifying PyTorch install..." -NoNewline
$torchCheck = & ".venv\Scripts\python.exe" -c "import torch; print(torch.__version__)" 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Host " OK (torch $torchCheck)" -ForegroundColor Green
} else {
    Write-Host " FAILED" -ForegroundColor Red
    Write-Host $torchCheck -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# ── 5. Done ───────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "=== Setup complete! ===" -ForegroundColor Green
Write-Host ""
Write-Host "You're all set. Open Godot and run the game." -ForegroundColor White
Write-Host "The GA server will start automatically when you enter a battle." -ForegroundColor White
Write-Host ""
Read-Host "Press Enter to close"
