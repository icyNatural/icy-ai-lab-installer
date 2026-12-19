# ICY My AI • Windows preview 3.0.0-preview.2

## Choose your path

Download the ZIP for the branch or release you are reading, extract all files, and double-click **START-HERE.cmd**.

| Choice | What you get |
| --- | --- |
| My personal AI | Local chat and notes; no Docker |
| Build with AI | Optional OpenCode coding agent |
| Full AI lab | Open WebUI and n8n automation |

For the coding path, complete My AI setup first, install [OpenCode](https://opencode.ai/docs/), then choose Build with AI. The launcher opens a practice project and asks for confirmation before launching. Select a local tool-capable model; the default chat model is not certified for agent tasks. A project directory is not a sandbox. Review agent permissions and commands before approval. No personal ICY applications are required.

Try the [first automation tutorial](examples/first-automation.md) after full lab setup.

## Start here for personal chat

1. Download the ZIP for your selected branch or release and extract all files.
2. Double-click **MY-AI.cmd** in the extracted folder. Keep the console open while chatting. Allow several GB of disk space and an internet connection for the first setup.
3. Give your assistant a name, add your interests, choose how it talks and click **Continue**. Try “Help me invent a weekend project.” Then ask “How can I finish that in two hours?”
4. Next time, search Windows for **ICY My AI** or use the desktop shortcut. Close the console to stop the chat server. Ollama can keep running.

The personal launcher uses winget for missing Node.js LTS and Ollama. Use Node 22 or newer. It checks local Ollama for likely chat models and downloads one if none are found (Llama 3.2 3B below 12 GB RAM, Qwen 3.5 4B otherwise). Model detection is heuristic. If a model fails, select another or run `ollama pull qwen3.5:4b` and click Refresh. For existing installations, `scripts/Agent-Home.cmd` opens the chat directly with Node and an already running Ollama.

The launcher copies the chat runtime to %LOCALAPPDATA%\IcyAILab\Personal. No Docker, WSL, cloud account or API key is required for this path. The browser connects to 127.0.0.1:47831 and the app calls Ollama at 127.0.0.1:11434. The app filters cloud-labelled models and does not change an existing Ollama service's settings.

**Memory and privacy.** Remember is on by default. The browser stores your profile, notes and latest 30 completed exchanges in plain local storage. Use session only on shared computers. Chat sends up to eight previous exchanges (last 1,500 characters per message) to the model. New chat clears the conversation and keeps your profile and notes. Forget everything clears the saved ICY chat and prior preview notes in this browser. Avoid secrets. Nothing from the author's personal applications is needed.

**Skills & project notes** lets you select a role or write instructions and load text or Markdown (first 30,000 characters). The model suggests search terms. The app includes up to five 900-character sections and reports their numbers. If planning fails, it uses the first sections. Check important answers. This assistant cannot browse the web, run commands or edit your files.

Run `node --test scripts/agent.test.mjs` for simulated inference tests. Windows setup and real model behavior still need validation.

## Optional full AI lab

Choose **Full AI lab** in START-HERE.cmd if you also want Docker, WSL, Open WebUI and n8n. The installer defaults to a single Qwen model. Use `-ModelPack light`, `-ModelPack balanced` or `-ModelPack coding` with Install-AI-Lab.ps1 for additional models.

### Full lab setup

1. Download and extract this preview branch ZIP.
2. **Double-click `START-HERE.cmd`** and choose **3 — Full AI lab**.
3. Click **Yes** on the Windows UAC prompt.

*No manual PowerShell execution policy commands required.*

---

## Overview & Architecture

```text
+-----------------------------------------------------------------------+
|                              WINDOWS HOST                             |
|                                                                       |
|  +---------------------+   +---------------------+   +-------------+  |
|  | Open WebUI          |   | n8n Workflows       |   | Ollama      |  |
|  | (Docker Container)  |   | (Docker Container)  |   | (Native API)|  |
|  | 127.0.0.1:3000      |   | 127.0.0.1:5678      |   | Port 11434  |  |
|  +----------+----------+   +----------+----------+   +------+------+  |
|             |                         |                     ^         |
|             +---- Docker Compose -----+                     |         |
|             |                                               |         |
|             v (host.docker.internal:11434) -----------------+         |
+-----------------------------------------------------------------------+
```

- **Host Ollama**: Native Windows inference engine with GPU/CPU acceleration.
- **Docker Compose Services**: Open WebUI (`http://localhost:3000`) and n8n (`http://localhost:5678`), bound strictly to `127.0.0.1` for local-only security.
- **Persistent Data**: Local workspace defaults to `%USERPROFILE%\AI-Lab`. Container data is stored in named Docker volumes (`open-webui-data`, `n8n-data`).

---

## Hardware Profiling, Benchmarking & Model Recommendations

The installer includes modular scripts to profile workstation hardware, benchmark model inference speeds, and automatically rank installed Ollama models:

### 1. Workstation Hardware & Model Profiler
Inspects CPU, System RAM, GPU/VRAM, Ollama version, and installed model roster:
```powershell
.\scripts\Profile-AI-Lab.ps1
```
Ranks installed models into three clear operational tiers:
- ⚡ **Fastest Model**: Lowest parameter/size footprint for instant latency.
- ⚖️ **Best Balanced Model**: Optimal speed and quality ratio for system memory.
- 💪 **Largest Practical Model**: Maximum model size that runs safely without thrashing swap memory.

### 2. Model Performance Benchmarking Utility
Measures LLM load time, sustained tokens per second, prompt processing speed, and RAM/GPU memory residency:
```powershell
.\scripts\Benchmark-AI-Lab.ps1 -Model qwen3.5:4b -Runs 3
```
- Benchmark results are automatically exported to `%USERPROFILE%\AI-Lab\logs\benchmark_<timestamp>.json` and `.csv`.

---

## Robust Systems Engineering Features (v2.1.0)

### 1. Phase-Based State Machine
The installer tracks progress across 10 durable execution phases saved in `%LOCALAPPDATA%\IcyAILab\installer-state.json`:
- `Preflight` -> `EnableWindowsFeatures` -> `AwaitingReboot` -> `VerifyWSL` -> `InstallApplications` -> `StartDocker` -> `StartServices` -> `PullModels` -> `CreateShortcuts` -> `Complete`

### 2. Persistent Installer Staging Directory
Before requesting a reboot, the installer copies runtime files (`Install-AI-Lab.ps1`, `config.json`, `docker/`, `scripts/`) to a permanent location:
```text
%LOCALAPPDATA%\IcyAILab\InstallerSource
```
`RunOnce` registry keys point to the staged copy, guaranteeing seamless auto-resume even if the Downloads directory is moved, deleted, or unmounted after reboot.

### 3. Clear 9-Stage User Experience
```text
[1/9] System checks & hardware diagnostics
[2/9] Preparing Windows features (WSL 2 & Virtual Machine Platform)
[3/9] Verifying WSL 2 Engine
[4/9] Installing applications via Winget
[5/9] Starting Docker Desktop
[6/9] Starting Open WebUI and n8n
[7/9] Configuring & pulling Ollama models
[8/9] Generating desktop shortcuts
[9/9] Final verification & status report
```

### 4. UAC Elevation & Mutex Protection
- Relaunches elevated process using `Start-Process powershell.exe -WorkingDirectory "$scriptWorkingDir" -ArgumentList "-NoExit ..."` so the window remains open and preserves working directory context.
- Global mutex (`Global\IcyAILabInstallerMutex`) prevents duplicate concurrent installer runs.

---

## Prerequisites

- **Operating System**: Windows 10 (Build 19041+) or Windows 11 (64-bit AMD64/ARM64).
- **Virtualization**: Hardware Virtualization enabled in system BIOS.
- **Package Manager**: Microsoft `winget` (included in Windows 10/11 App Installer).
- **Free Disk Space**: Minimum 15 GB free disk space.

> **Docker Desktop Licensing Note**: Docker Desktop is free for personal use, education, open-source projects, and small businesses (<250 employees and <$10M annual revenue). Commercial use in larger organizations requires a paid subscription.

---

## Ollama Model Packs

Model pack definitions and RAM recommendations are maintained in `config.json`:

| Pack Key | RAM Requirement | Est. Disk Space | Models Included |
| :--- | :--- | :--- | :--- |
| **starter (default)** | 8 GB recommended minimum | ~4 GB | qwen3.5:4b |
| **`light`** | < 12 GB RAM | ~8.5 GB | `qwen3.5:4b`, `gemma3:4b`, `llama3.2:3b`, `nomic-embed-text` |
| **`balanced`** | 12–23 GB RAM | ~14.0 GB | `qwen3.5:4b`, `deepseek-r1:8b`, `gemma3:4b`, `qwen2.5-coder:7b`, `llama3.2:3b`, `nomic-embed-text` |
| **`coding`** | $\ge$ 16 GB RAM | ~12.5 GB | `qwen3.5:4b`, `qwen2.5-coder:7b`, `deepseek-r1:8b`, `nomic-embed-text` |

---

## Management Scripts Suite (`scripts/`)

- **Start Services**: `.\scripts\Start-AI-Lab.ps1`
- **Stop Services**: `.\scripts\Stop-AI-Lab.ps1`
- **Update Environment & Services**: `.\scripts\Update-AI-Lab.ps1`
- **Hardware Profile & Ranking**: `.\scripts\Profile-AI-Lab.ps1`
- **Benchmark Model Speeds**: `.\scripts\Benchmark-AI-Lab.ps1`
- **Backup User Data & Docker Volumes**: `.\scripts\Backup-AI-Lab.ps1`
- **Restore Archive**: `.\scripts\Restore-AI-Lab.ps1 -BackupPath "..\backups\AI-Lab-Backup-20260803-120000.zip"`
- **Non-Destructive System Repair**: `.\scripts\Repair-AI-Lab.ps1`
- **Manage Ollama Models**: `.\scripts\Manage-Models.ps1 -Action recommend`

---

## License

Distributed under the [MIT License](LICENSE).
