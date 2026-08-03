<#
.SYNOPSIS
    ZLUDA Launcher GUI
.DESCRIPTION
    A polished Windows Forms graphical interface for launching applications wrapped with ZLUDA.
    Features privacy-first local configuration and trace logging management.
#>

# Ensure script runs with Single-Threaded Apartment (STA) state required for Windows Forms
if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    Start-Process powershell.exe `
        -ArgumentList @(
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-STA",
            "-File",
            "`"$PSCommandPath`""
        )
    exit
}

# Load necessary .NET Assemblies for GUI rendering
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

# -----------------------------------------------------------------------------
# Configuration & Paths
# -----------------------------------------------------------------------------
# Determine the root directory where the script is currently executing from
$ScriptDir   = Split-Path -Parent $PSCommandPath
if (-not $ScriptDir) {
    $ScriptDir = (Get-Location).Path
}

# Define paths for local settings storage and diagnostic trace logs
$ConfigDir   = Join-Path $ScriptDir "ZludaLauncherData"
$ConfigPath  = Join-Path $ConfigDir "config.json"
$TraceLogDir = Join-Path $ScriptDir "ZludaTraceLogs"

# -----------------------------------------------------------------------------
# Settings Management Functions
# -----------------------------------------------------------------------------
# Loads application preferences from the local JSON configuration file if it exists
function Load-Settings {
    if (Test-Path $ConfigPath) {
        try {
            return Get-Content $ConfigPath -Raw | ConvertFrom-Json
        }
        catch {}
    }
    # Return default empty parameters if config is missing or invalid
    return [PSCustomObject]@{
        ZludaDir = ""
        AppPath  = ""
        AppArgs  = ""
    }
}

# Saves current UI form parameters to a local JSON settings file for persistence
function Save-Settings {
    param(
        [string]$ZludaDir,
        [string]$AppPath,
        [string]$AppArgs
    )

    # Automatically create the config directory structure if it doesn't already exist
    if (-not (Test-Path $ConfigDir)) {
        New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
    }

    # Optimise and serialise parameters into a UTF-8 encoded JSON configuration file
    [PSCustomObject]@{
        ZludaDir = $ZludaDir
        AppPath  = $AppPath
        AppArgs  = $AppArgs
    } | ConvertTo-Json | Set-Content -Path $ConfigPath -Encoding UTF8
}

$Settings = Load-Settings
$script:LaunchedProcess = $null

# -----------------------------------------------------------------------------
# GUI Component Helpers
# -----------------------------------------------------------------------------
# Helper function to dynamically spawn standardised form labels
function New-Label {
    param($Text, $X, $Y, $Width = 560)
    $c = New-Object System.Windows.Forms.Label
    $c.Text      = $Text
    $c.Location  = New-Object System.Drawing.Point($X, $Y)
    $c.Size      = New-Object System.Drawing.Size($Width, 20)
    $c.Font      = New-Object System.Drawing.Font("Segoe UI", 9)
    $c.ForeColor = [System.Drawing.Color]::FromArgb(40, 40, 40)
    return $c
}

# Helper function to standardise text input boxes across the layout
function New-TextBox {
    param($X, $Y, $Width)
    $c = New-Object System.Windows.Forms.TextBox
    $c.Location = New-Object System.Drawing.Point($X, $Y)
    $c.Size     = New-Object System.Drawing.Size($Width, 25)
    $c.Font     = New-Object System.Drawing.Font("Segoe UI", 9.5)
    return $c
}

# Helper function to generate clean, consistent interactive button controls
function New-Button {
    param($Text, $X, $Y, $Width = 90)
    $c = New-Object System.Windows.Forms.Button
    $c.Text                    = $Text
    $c.Location                = New-Object System.Drawing.Point($X, $Y)
    $c.Size                    = New-Object System.Drawing.Size($Width, 28)
    $c.Font                    = New-Object System.Drawing.Font("Segoe UI", 9)
    $c.UseVisualStyleBackColor = $true
    return $c
}

# -----------------------------------------------------------------------------
# Main Window Layout
# -----------------------------------------------------------------------------
# Initialise the primary application window with fixed dimensions and customised styling
$Form                  = New-Object System.Windows.Forms.Form
$Form.Text             = "ZLUDA Launcher GUI"
$Form.Size             = New-Object System.Drawing.Size(635, 480)
$Form.StartPosition    = "CenterScreen"
$Form.FormBorderStyle  = "FixedDialog"
$Form.MaximizeBox      = $false
$Form.Font             = New-Object System.Drawing.Font("Segoe UI", 9)
$Form.BackColor        = [System.Drawing.Color]::FromArgb(245, 246, 248)

# 1. ZLUDA Directory Section
$Form.Controls.Add((New-Label "ZLUDA Directory (contains zluda.exe):" 20 18))
$txtZludaDir = New-TextBox 20 42 470
$txtZludaDir.Text = $Settings.ZludaDir
$btnZludaDir = New-Button "Browse..." 500 41 100
$Form.Controls.Add($txtZludaDir)
$Form.Controls.Add($btnZludaDir)

# 2. Application Path Section
$Form.Controls.Add((New-Label "Application to launch:" 20 80))
$txtAppPath = New-TextBox 20 104 470
$txtAppPath.Text = $Settings.AppPath
$btnAppPath = New-Button "Browse..." 500 103 100
$Form.Controls.Add($txtAppPath)
$Form.Controls.Add($btnAppPath)

# 3. Application Arguments Section
$Form.Controls.Add((New-Label "Application arguments:" 20 142))
$txtArgs = New-TextBox 20 166 580
$txtArgs.Text = $Settings.AppArgs
$Form.Controls.Add($txtArgs)

# 4. Trace Checkbox Section
$chkTrace = New-Object System.Windows.Forms.CheckBox
$chkTrace.Text     = "Enable ZLUDA trace logging"
$chkTrace.Location = New-Object System.Drawing.Point(20, 206)
$chkTrace.Size     = New-Object System.Drawing.Size(580, 22)
$chkTrace.Font     = New-Object System.Drawing.Font("Segoe UI", 9)
$Form.Controls.Add($chkTrace)

# 5. Command Preview Section
$Form.Controls.Add((New-Label "Command preview:" 20 236))
$txtPreview = New-TextBox 20 260 580
$txtPreview.ReadOnly  = $true
$txtPreview.BackColor = [System.Drawing.Color]::FromArgb(235, 237, 240)
$Form.Controls.Add($txtPreview)

# 6. Action Buttons Section
$btnLaunch   = New-Button "Launch via ZLUDA" 20 300 160
$btnOpenLogs = New-Button "Open Trace Logs" 190 300 150
$Form.Controls.Add($btnLaunch)
$Form.Controls.Add($btnOpenLogs)

# 7. Status Log Section
$Form.Controls.Add((New-Label "Status:" 20 338))
$txtLog = New-Object System.Windows.Forms.TextBox
$txtLog.Location   = New-Object System.Drawing.Point(20, 358)
$txtLog.Size       = New-Object System.Drawing.Size(580, 90)
$txtLog.Multiline  = $true
$txtLog.ScrollBars = "Vertical"
$txtLog.ReadOnly   = $true
$txtLog.Font       = New-Object System.Drawing.Font("Consolas", 8.5)
$txtLog.BackColor  = [System.Drawing.Color]::White
$Form.Controls.Add($txtLog)

# -----------------------------------------------------------------------------
# Runtime Helpers & Events
# -----------------------------------------------------------------------------
# Custom logging function. Every message is appended to the Status box (thread-safe)
# as well as written to the console, so the GUI actually shows what happened instead
# of just a static "success"/"fail" word.
function Write-Log {
    param($Message)

    $line = "[$(Get-Date -Format HH:mm:ss)] $Message`r`n"

    $append = {
        $txtLog.AppendText($line)
        $txtLog.SelectionStart = $txtLog.TextLength
        $txtLog.ScrollToCaret()
        $txtLog.Update()
        [System.Windows.Forms.Application]::DoEvents()
    }

    if ($txtLog.InvokeRequired) {
        $txtLog.Invoke($append)
    } else {
        & $append
    }

    Write-Host $Message
}

# Updates the live command preview text box based on user modifications to directory, arguments, or flags
function Update-Preview {
    $zludaDirText = $txtZludaDir.Text.Trim()
    $exe = if ($zludaDirText) { Join-Path $zludaDirText "zluda.exe" } else { "[set ZLUDA directory]\zluda.exe" }
    $traceFlag = if ($chkTrace.Checked) { "--zluda-trace " } else { "" }
    $argsStr = if ($txtArgs.Text.Trim()) { " " + $txtArgs.Text.Trim() } else { "" }
    $app = if ($txtAppPath.Text) { $txtAppPath.Text } else { "[application.exe]" }

    # Mirrors exactly what the Launch handler builds below, so what you see here
    # is what actually runs.
    $txtPreview.Text = "$exe $traceFlag-- $app$argsStr"
}

# Opens an OpenFileDialog modified to function as a directory selection browser
function Select-Folder {
    param([string]$Title, [string]$InitialDirectory)
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title             = $Title
    $dlg.CheckFileExists = $false
    $dlg.CheckPathExists = $true
    $dlg.ValidateNames   = $false
    $dlg.Multiselect     = $false
    $dlg.FileName        = "Select this folder"
    $dlg.Filter          = "Folders|`n"

    if ($InitialDirectory -and (Test-Path $InitialDirectory)) {
        $dlg.InitialDirectory = $InitialDirectory
    }

    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        return (Split-Path $dlg.FileName -Parent)
    }
    return $null
}

# Safely attempts to gracefully stop any active wrapped application process tree
function Stop-LaunchedProcess {
    param([int]$TimeoutMs = 3000)
    $proc = $script:LaunchedProcess
    if (-not $proc) { return }

    try {
        if (-not $proc.HasExited) {
            Write-Log "Stopping launched process (PID $($proc.Id))..."
            try {
                # Forcefully terminate the process tree using taskkill
                Start-Process -FilePath "taskkill.exe" -ArgumentList @("/PID", $proc.Id, "/T", "/F") -WindowStyle Hidden -Wait -ErrorAction Stop
            }
            catch {
                # Fallback to standard process kill method if taskkill fails
                $proc.Kill()
            }
            $proc.WaitForExit($TimeoutMs) | Out-Null
        }
    }
    catch {
        Write-Log ("Error stopping process: " + $_.Exception.Message)
    }
}

# Event bindings - Live-update command line preview on input modifications
$txtZludaDir.Add_TextChanged({ Update-Preview })
$txtAppPath.Add_TextChanged({ Update-Preview })
$txtArgs.Add_TextChanged({ Update-Preview })
$chkTrace.Add_CheckedChanged({ Update-Preview })

# Event bindings - Open file or folder browsing dialogs
$btnZludaDir.Add_Click({
    $folder = Select-Folder -Title "Select ZLUDA directory" -InitialDirectory $txtZludaDir.Text
    if ($folder) { $txtZludaDir.Text = $folder }
})

$btnAppPath.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Select application"
    $dlg.Filter = "Executables (*.exe)|*.exe|All files (*.*)|*.*"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtAppPath.Text = $dlg.FileName
    }
})

# Event bindings - Open directory browser pointing to trace logs
$btnOpenLogs.Add_Click({
    if (-not (Test-Path $TraceLogDir)) {
        [System.Windows.Forms.MessageBox]::Show(
            "No ZLUDA trace logs found. Run with 'Enable ZLUDA trace logging' checked first.",
            "No logs",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        )
        return
    }
    Start-Process explorer.exe $TraceLogDir
})

# Event bindings - Core logic for validating inputs, configuring environment variables, and executing the app via ZLUDA
$btnLaunch.Add_Click({
    $zludaDir = $txtZludaDir.Text.Trim()
    $appPath  = $txtAppPath.Text.Trim()
    $appArgs  = $txtArgs.Text.Trim()

    # Input validations
    if (-not $zludaDir) {
        Write-Log "Set the ZLUDA directory first."
        return
    }

    $zludaExe = Join-Path $zludaDir "zluda.exe"
    if (-not (Test-Path $zludaExe)) {
        Write-Log "zluda.exe not found in: $zludaDir"
        return
    }

    if (-not (Test-Path $appPath)) {
        Write-Log "Application not found."
        return
    }

    try {
        # Construct argument array for process execution
        $arguments = New-Object System.Collections.Generic.List[string]
        if ($chkTrace.Checked) { $arguments.Add("--zluda-trace") }
        $arguments.Add("--")
        $arguments.Add($appPath)

        # Parse application arguments using regex to appropriately handle quoted spaces
        if ($appArgs) {
            $argMatches = [regex]::Matches($appArgs, '(?:"[^"]+"|\S+)')
            foreach ($m in $argMatches) {
                $arguments.Add($m.Value.Trim('"'))
            }
        }

        Write-Log "Launching: $zludaExe $($arguments -join ' ')"
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName             = $zludaExe
        $psi.WorkingDirectory     = Split-Path $appPath
        $psi.UseShellExecute      = $false
        $psi.RedirectStandardOutput = $false
        $psi.RedirectStandardError  = $false
        $psi.CreateNoWindow       = $false

        # Inject environment variable overrides optimised for ZLUDA/CUDA emulation
        $psi.EnvironmentVariables["CUDA_VISIBLE_DEVICES"]    = "0"
        $psi.EnvironmentVariables["HIP_VISIBLE_DEVICES"]    = "0"
        $psi.EnvironmentVariables["CUDA_LAUNCH_BLOCKING"]    = "0"

        # Manage logging environment path conditional on checkbox status
        if ($chkTrace.Checked) {
            if (-not (Test-Path $TraceLogDir)) {
                New-Item -ItemType Directory -Path $TraceLogDir -Force | Out-Null
            }
            $psi.EnvironmentVariables["ZLUDA_LOG_DIR"] = $TraceLogDir
        } else {
            $psi.EnvironmentVariables.Remove("ZLUDA_LOG_DIR")
        }

        # Format final command arguments with proper escaping
        $quoted = foreach ($arg in $arguments) {
            if ($arg -match '[\s"]') { '"' + $arg.Replace('"', '\"') + '"' } else { $arg }
        }
        $psi.Arguments = $quoted -join " "

        # Initialise and track process execution
        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = $psi
        $process.EnableRaisingEvents = $true

        $process.Start() | Out-Null
        $script:LaunchedProcess = $process

        Write-Log "Started PID $($process.Id)."

        # Event handler cleanup trigger once the process exits.
        #
        # Register-ObjectEvent's -Action block runs in a scope rooted at
        # global, not in this script's own scope -- it cannot reliably see
        # Write-Log, $txtLog, or $script: variables directly. Instead we
        # pass the textbox in via -MessageData and get the process that
        # raised the event via the automatic $Event.Sender variable, both
        # of which are guaranteed available inside the action regardless
        # of scope.
        Register-ObjectEvent -InputObject $process -EventName Exited -MessageData $txtLog -Action {
            $tb   = $Event.MessageData
            $proc = $Event.Sender

            try {
                $code = $proc.ExitCode
            }
            catch {
                $code = "unknown"
            }

            $status = if ($code -eq 0) { "likely success" } else { "likely failure" }
            $line = "[$(Get-Date -Format HH:mm:ss)] Process exited with code $code ($status).`r`n"

            $append = {
                $tb.AppendText($line)
                $tb.SelectionStart = $tb.TextLength
                $tb.ScrollToCaret()
                $tb.Update()
                [System.Windows.Forms.Application]::DoEvents()
            }.GetNewClosure()

            if ($tb.InvokeRequired) {
                $tb.Invoke($append)
            } else {
                & $append
            }
        } | Out-Null

        # Persist successful configuration state
        Save-Settings -ZludaDir $zludaDir -AppPath $appPath -AppArgs $appArgs
    }
    catch {
        Write-Log ("ERROR: " + $_.Exception.Message)
    }
})

# Form lifecycle event handlers
$Form.Add_Shown({
    Update-Preview
    Write-Log "Ready."
    $Form.Activate()
})

$Form.Add_FormClosing({
    Write-Log "Closing launcher..."
    try {
        Get-EventSubscriber -ErrorAction SilentlyContinue | Unregister-Event -ErrorAction SilentlyContinue
        Stop-LaunchedProcess
        Save-Settings -ZludaDir $txtZludaDir.Text.Trim() -AppPath $txtAppPath.Text.Trim() -AppArgs $txtArgs.Text.Trim()
    }
    catch {
        Write-Log ("Cleanup error: " + $_.Exception.Message)
    }
})

# -----------------------------------------------------------------------------
# Run Application
# -----------------------------------------------------------------------------
# Display the GUI window modally to start the application loop
[void]$Form.ShowDialog()