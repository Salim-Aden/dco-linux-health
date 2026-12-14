# Linux Server Health Check — RAID · SMART · Optical

> **A Bash tool that diagnoses a Linux server's storage and optical health in one command — plus two reproduced data-center failures I broke and recovered.**

![Bash](https://img.shields.io/badge/Bash-4EAA25?logo=gnubash&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?logo=linux&logoColor=black)
![RAID](https://img.shields.io/badge/RAID-mdadm-informational)
![Layer 1](https://img.shields.io/badge/Layer--1-Fiber%2FOptical-blue)

## 📋 Overview
This project is a health-check tool and hands-on lab covering the layers a **data-center technician** actually touches: the **disk array (RAID)**, the **physical disks (SMART)**, and the **optical network link (DOM light levels)**. The script runs all three checks and returns a single **pass/fail** with a non-zero exit code on any fault — so failures surface through monitoring instead of someone eyeballing output. All destructive testing runs on **throwaway loopback storage**, so it never touches a real disk.

## 🔨 What I built
- **`health_check.sh`** — reads `/proc/mdstat` + `mdadm --detail` (array), `smartctl -H` (disk), and `ethtool` DOM data (optical Rx power vs SFF-8472 alarm thresholds), then prints a per-check result and exits `0` (healthy) / `1` (attention).
- **A loopback RAID1 sandbox** — two image files mirrored as `/dev/md0`, so I can fail and rebuild a disk safely.
- **Two incident labs** — I broke the array and the optic on purpose and recovered both, documenting symptom → diagnosis → fix.

## 🎯 What it demonstrates
| Area | Skill shown |
|---|---|
| **Linux CLI diagnostics** | `mdadm`, `smartctl`, `ethtool`, `/proc/mdstat`, exit-code-driven scripting |
| **Storage / RAID** | Build → degrade → rebuild a RAID1 mirror; read array state |
| **Optical / Layer 1** | Decode DOM Rx power against SFF-8472 alarm thresholds |
| **Automation** | Collapse three manual checks into one monitorable signal |

## ⚙️ How it works
```mermaid
flowchart LR
    A[health_check.sh] --> B[RAID<br/>mdadm --detail]
    A --> C[SMART<br/>smartctl -H]
    A --> D[Optical<br/>DOM Rx dBm]
    B --> E{All OK?}
    C --> E
    D --> E
    E -->|yes| F[exit 0 · ALL HEALTHY]
    E -->|no| G[exit 1 · ATTENTION NEEDED]
```

## ▶️ Usage
```bash
sudo ./health_check.sh /dev/sda mock_dom.txt
```
```text
[1] RAID (mdadm)      OK   /dev/md0 -> clean
[2] SMART (/dev/sda)  OK   /dev/sda -> PASSED
[3] Optical           OK   Rx -3.00 dBm
RESULT: ALL HEALTHY
```

## 🔧 Incident labs
Each lab injects a real failure, diagnoses it, and verifies the fix — the reasoning matters more than the commands.

**1. Degraded RAID array.** I failed a mirror member, confirmed the degraded state (`[2/1] [_U]`, member `faulty`), then restored redundancy with `--remove` / `--add` and verified the rebuild back to `[UU] clean`. The array keeps serving data while degraded but has **zero redundancy** until rebuilt — so response speed is the point.

**2. Out-of-spec optical link.** I drove the transceiver's Rx power below the Loss-of-Signal floor (−18 dBm); the tool flagged an **ALARM** (normal −2 to −9 dBm). Resolution follows real Layer-1 procedure — read DOM, **inspect → clean → inspect** the endface, reseat, replace the optic — because optical faults are hardware, not configuration.

Full step-by-step walkthrough → [`PROJECT1_RUNBOOK.md`](PROJECT1_RUNBOOK.md)

## 📊 Optical thresholds (SFF-8472 DOM)
| Rx power (dBm) | Verdict |
|---|---|
| −2 to −9 | OK |
| < −9 or > −1 | Warning |
| ≤ −18 (LOS) or ≥ +1 | Alarm |

## 💡 Key takeaways
- A RAID1 array survives a disk failure **degraded** — but has no redundancy until rebuilt, so detection speed matters.
- Optical faults live at **Layer 1**: light levels and endface cleanliness are checked before touching software.
- One exit-code signal turns three manual checks into something monitoring can catch — failures found by alert, not by eye.

<sub>Salim Aden — Network & Data Center Infrastructure · Columbus, OH · salimk44d@gmail.com</sub>
