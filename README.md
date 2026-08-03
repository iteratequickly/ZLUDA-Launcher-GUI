# ZLUDA Launcher GUI

<p align="center">
  <strong>Run CUDA applications on AMD GPUs, locally, transparently, and on your terms.</strong>
</p>

A **local-first Windows GUI** for launching CUDA applications through [ZLUDA](https://github.com/vosen/ZLUDA), allowing them to run on AMD hardware. There are **no external servers, no telemetry, and no hidden configuration**. Everything runs as a single, dependency-free PowerShell script.

> **Disclaimer:** This project is not affiliated with, endorsed by, or supported by ZLUDA, AMD, or NVIDIA. It is an independent convenience wrapper around the official `zluda.exe` launcher.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Downloads](https://img.shields.io/github/downloads/iteratequickly/ZLUDA-Launcher-GUI/total.svg?label=Downloads)](https://github.com/iteratequickly/ZLUDA-Launcher-GUI/releases)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-blue)](https://learn.microsoft.com/powershell/)
[![Platform](https://img.shields.io/badge/platform-Windows-lightgrey)](#requirements)
[![ZLUDA](https://img.shields.io/badge/requires-ZLUDA-orange)](https://github.com/vosen/ZLUDA)

<p align="center">
  <img src="https://raw.githubusercontent.com/iteratequickly/ZLUDA-Launcher-GUI/refs/heads/main/assets/banner.png" alt="ZLUDA Launcher GUI Preview" width="800">
</p>


---

## ✨ Why This Tool Exists

Running CUDA software through ZLUDA on Windows means juggling directory paths, environment variables, and trace flags manually every time. This launcher wraps everything up in a small interface so that you can configure it once and forget about it.

**What makes it different:**

* 🔒 **Privacy-first:** Every file it writes (settings and trace logs) lives in a plain folder next to the script. Nothing touches `%TEMP%`, `%APPDATA%`, or the Windows Registry.
* 💾 **Zero-friction persistence:** Set your ZLUDA path and application once, and it is remembered the next time you launch the tool. No reconfiguration is required.
* 👀 **Transparent by design:** A live command preview shows you exactly what will run before you click **Launch**. There is no black box.
* 🧹 **Clean shutdown:** Closing the launcher stops the wrapped process (and any child processes it spawned) instead of leaving orphaned tasks behind.
* 🗑️ **Delete to uninstall:** There is no installer and no Registry entries. Delete the folder and the launcher is gone.

---

## 🚀 Getting Started

### Requirements

* **Windows** with PowerShell 5.1 or later (included with Windows 10 and Windows 11).
* **[ZLUDA](https://github.com/vosen/ZLUDA/releases)** downloaded and extracted somewhere on your system.
* **AMD Software: Adrenalin Edition** (current GPU driver) and the **AMD HIP SDK / ROCm** installed.
* A CUDA application built with a toolkit version compatible with your ZLUDA release. See [Compatibility Notes](#-compatibility-notes).

### Installation

1. **Download the latest release:**

   * Visit the [Release Page](https://github.com/iteratequickly/ZLUDA-Launcher-GUI/releases/tag/v1.0).
   * Download the `ZLUDA-Launcher-GUI-v1.0.zip` file.
   * Extract the ZIP file to a permanent location. Do not delete this folder, as it contains the launcher files.

2. Right-click the script and select **Run with PowerShell** (the script automatically relaunches itself in STA mode if required).

### How to Use

1. Click **Browse** next to **ZLUDA Directory** and select the folder containing `zluda.exe`.
2. Click **Browse** next to **Application to launch** and select the `.exe` you want to run through ZLUDA.
3. Add any **application arguments** (optional). Quote arguments that contain spaces.
4. Tick **Enable ZLUDA trace logging** if you want diagnostic output for troubleshooting.
5. Click **Launch via ZLUDA**.

Your settings are saved automatically and reloaded the next time you open the launcher.

---

## 🔐 Privacy & Local Storage

### What data does this tool collect?

**None.** Everything happens locally in a folder next to the script:

```text
ZLUDA-Launcher-GUI-v1.0\
├── ZLUDA-Launcher-GUI.ps1
├── ZludaLauncherData\
│   └── config.json        ← saved ZLUDA directory, application path, and arguments
└── ZludaTraceLogs\         ← created only if trace logging is enabled
```

* No external network requests.
* No analytics or telemetry.
* No Registry writes.
* Settings persist only in `config.json`, which you can delete or edit manually at any time.

### How does it invoke ZLUDA?

It follows ZLUDA's documented Windows usage exactly:

```text
<ZLUDA_DIRECTORY>\zluda.exe -- <APPLICATION> <APPLICATION_ARGUMENTS>
```

When trace logging is enabled, the launcher sets the `ZLUDA_LOG_DIR` environment variable to point to `ZludaTraceLogs\` for the launched process. Nothing more.

### Can I audit the code?

Yes. It is a single, readable PowerShell script with no external dependencies or compiled binaries. See [How It Works](#️-how-it-works) below for an overview of the process.

---

## 🌍 Compatibility

| Requirement          | Notes                                                                  |
| -------------------- | ---------------------------------------------------------------------- |
| Windows 10 / 11      | PowerShell 5.1 is included by default                                  |
| AMD GPU              | Must be on ZLUDA's supported architecture list; check current releases |
| HIP SDK / ROCm       | Required; confirm with `echo %HIP_PATH%`                               |
| CUDA build toolchain | Only required if you are compiling your own test applications          |

---

## ❓ Frequently Asked Questions

<details>
<summary><strong>I get "CUDA driver version is insufficient for CUDA runtime version." What does that mean?</strong></summary>

<br>

The CUDA toolkit version used to *compile* the application does not match what your ZLUDA build supports. This is not something the launcher controls. Check the [ZLUDA changelog](https://github.com/vosen/ZLUDA/releases) for the CUDA version range your specific build targets, and recompile the application with a matching `nvcc` version if necessary.

</details>

<details>
<summary><strong>I get "error C1189: unsupported Visual Studio version" when compiling with nvcc.</strong></summary>

<br>

Add `-allow-unsupported-compiler` to your `nvcc` command. This happens when an older CUDA toolkit does not recognise a newer Visual Studio release.

</details>

<details>
<summary><strong>I get "error STL1002: Unexpected compiler version" when compiling.</strong></summary>

<br>

Recent MSVC STL headers reject older CUDA toolkits by default. Add `-D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH` alongside `-allow-unsupported-compiler`.

</details>

<details>
<summary><strong>Does this work with brand-new AMD GPUs?</strong></summary>

<br>

It depends on both AMD's HIP SDK and ZLUDA supporting that GPU architecture. Very recent GPU generations sometimes receive only preview-level support initially. If you are using new hardware and encounter persistent errors, check for a newer ZLUDA build before assuming it is a launcher configuration problem.

</details>

<details>
<summary><strong>How do I switch between multiple installed CUDA toolkit versions?</strong></summary>

<br>

Multiple CUDA toolkits can coexist on one machine. Either reorder your system `PATH` so that your preferred version's `bin` folder comes first, or invoke `nvcc.exe` using its full path when compiling.

</details>

<details>
<summary><strong>Where are my settings stored, and how do I reset them?</strong></summary>

<br>

In `ZludaLauncherData\config.json`, next to the script. Delete the file (or the entire folder) to restore the default settings. Nothing else on your system is affected.

</details>

---

### ⚠️ Limitations & Constraints

* **Not a ZLUDA patch:** This is a convenience wrapper around the official `zluda.exe`; it cannot work around genuine ZLUDA or hardware compatibility limitations.
* **Moving target:** ZLUDA and AMD compatibility changes between releases. Consult the [ZLUDA repository](https://github.com/vosen/ZLUDA) directly for the current supported hardware and CUDA toolkit versions.
* **Windows only:** Built with Windows Forms. Cross-platform support is not planned.

---

## 🛠️ How It Works

```mermaid
flowchart TD
Start([Launch Script]) --> STA{STA Thread?}
STA -->|No| Restart[Restart PowerShell in STA Mode]
STA -->|Yes| GUI[Load Windows Forms GUI]
GUI --> Config[Load Local Config]
Config --> Input[Select ZLUDA + Application]
Input --> Validate{Validation}
Validate -->|Fail| Error[Display Error]
Validate -->|Pass| Build[Build ZLUDA Command]
Build --> Env[Configure Environment Variables]
Env --> Trace{Trace Enabled?}
Trace -->|Yes| Logs[Create Trace Directory]
Trace -->|No| Launch
Logs --> Launch[Start zluda.exe]
Launch --> Monitor[Monitor Process]
Monitor --> Exit([Application Exit])
Exit --> Save[Save Configuration]
```

The script is a single, readable PowerShell file with no external dependencies or compiled binaries. Feel free to open it directly and read through it.

---

## ⚖️ Licence and Terms

### Disclaimer

This software is provided "as is", without warranty of any kind. It is an independent tool and is not affiliated with ZLUDA, AMD, or NVIDIA. The authors are not responsible for hardware compatibility issues, data loss, or any other consequences arising from the use of this tool.

### Licence

This project is licensed under the **MIT Licence**. See the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgements

Built as a convenience layer on top of:

* [ZLUDA by vosen](https://github.com/vosen/ZLUDA): the CUDA-on-AMD compatibility layer that makes this possible.
