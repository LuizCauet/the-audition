# The Audition

epic game pogchamp

## Important Setup!!

### Windows
Run **Win_HENDRIX_SETUP.ps1** (right-click → Run with PowerShell).

If Windows blocks the script with an execution policy error, open PowerShell and run this once:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Then run Win_HENDRIX_SETUP.ps1 again.

---

### macOS
Run **MacOS_HENDRIX_SETUP.command** (double-click in Finder).

If macOS blocks it with a Gatekeeper warning, run these once in Terminal from the repo root:

```bash
chmod +x ./MacOS_HENDRIX_SETUP.command
xattr -d com.apple.quarantine ./MacOS_HENDRIX_SETUP.command
```

Then double-click it again.

If Python is not installed, the script will tell you. Easiest install via Homebrew:

```bash
brew install python@3.12
```

If you need homebrew you can get it here -> https://brew.sh
