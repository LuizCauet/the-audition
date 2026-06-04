#!/bin/bash
# Hendrix Engine — One-click setup script (macOS)
# Double-click this file in Finder to run it.
# If blocked by Gatekeeper, see README.md for the one-time fix.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HENDRIX_DIR="$SCRIPT_DIR/Hendrix Engine"

cd "$HENDRIX_DIR"

echo ""
echo "=== Hendrix Engine Setup (macOS) ==="
echo ""

# ── 1. Check Python ───────────────────────────────────────────────────────────
echo -n "Checking for Python 3..."
if command -v python3 &>/dev/null; then
    PY_VERSION=$(python3 --version)
    echo " found: $PY_VERSION"
else
    echo " NOT FOUND"
    echo ""
    echo "Please install Python 3.11 or newer. Recommended via Homebrew:"
    echo "  brew install python@3.12"
    echo ""
    echo "If you don't have Homebrew: https://brew.sh"
    echo "Or download Python directly: https://www.python.org/downloads/"
    echo ""
    read -p "Press Enter to exit..."
    exit 1
fi

# ── 2. Create venv ────────────────────────────────────────────────────────────
if [ -f ".venv/bin/python" ]; then
    echo "Virtual environment already exists, skipping creation."
else
    echo "Creating virtual environment..."
    python3 -m venv .venv
    echo "Done."
fi

# ── 3. Install dependencies ───────────────────────────────────────────────────
echo ""
echo "Installing dependencies (this may take a few minutes on first run)..."
.venv/bin/pip install -r requirements.txt --quiet
echo "Done."

# ── 4. Verify torch ───────────────────────────────────────────────────────────
echo ""
echo -n "Verifying PyTorch install..."
TORCH_VER=$(.venv/bin/python -c "import torch; print(torch.__version__)" 2>&1)
if [ $? -eq 0 ]; then
    echo " OK (torch $TORCH_VER)"
else
    echo " FAILED"
    echo "$TORCH_VER"
    read -p "Press Enter to exit..."
    exit 1
fi

# ── 5. Done ───────────────────────────────────────────────────────────────────
echo ""
echo "=== Setup complete! ==="
echo ""
echo "You're all set. Open Godot and run the game."
echo "The GA server will start automatically when you enter a battle."
echo ""
read -p "Press Enter to close..."
