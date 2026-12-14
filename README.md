# dco-linux-health

> **One Bash tool that reports a Linux server's RAID, disk (SMART), and optical/NIC health as a single pass/fail — plus hands-on labs that break and recover a degraded array and a failing optical link.**

![Bash](https://img.shields.io/badge/Bash-4EAA25?logo=gnubash&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?logo=linux&logoColor=black)
![RAID](https://img.shields.io/badge/RAID-mdadm-informational)
![Layer 1](https://img.shields.io/badge/Layer--1-Fiber%2FOptical-blue)
![Focus](https://img.shields.io/badge/Data%20Center-Technician-success)

Part of a Data Center Technician portfolio — Layer-1-to-OS diagnostics that physical-infrastructure techs run every day. Built on throwaway loopback storage so the lab never touches a real disk.

---

## 🎯 What this demonstrates

| Area | Skill shown |
|---|---|
| **Linux CLI diagnostics** | `mdadm`, `smartctl`, `ethtool`, `/proc/mdstat`, exit-code-driven scripting |
| **Storage / RAID** | Build → degrade → rebuild a RAID1 mirror; read array state |
| **Optical / Layer 1** | Decode DOM (Digital Optical Monitoring) Rx power vs SFF-8472 alarm thresholds |
| **Automation** | Collapse three manual checks into one monitorable health signal |

## 🧭 How it works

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

## 🚀 Usage

```bash
sudo ./health_check.sh [disk] [dom_file]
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

### 1. Degraded RAID array
Fail a mirror member → confirm the degraded state (`[2/1] [_U]`, member `faulty`) → restore redundancy with `--remove` / `--add` → verify the rebuild returns the array to `[UU] clean`. The array keeps serving data while degraded but carries **zero redundancy** until rebuilt — so response speed is the point.

### 2. Out-of-spec optical link
Drive the transceiver's Rx power below the Loss-of-Signal floor (−18 dBm); the tool flags an **ALARM** (normal −2 to −9 dBm). Resolution follows real Layer-1 procedure — read DOM, **inspect → clean → inspect** the endface, reseat, replace the optic — because optical faults are hardware, not configuration.

Full walkthrough with expected output → [`PROJECT1_RUNBOOK.md`](PROJECT1_RUNBOOK.md)

## 📊 Optical thresholds (SFF-8472 DOM)

| Rx power (dBm) | Verdict |
|---|---|
| −2 to −9 | OK |
| < −9 or > −1 | Warning |
| ≤ −18 (LOS) or ≥ +1 | Alarm |

## 🗂️ Repo layout

```
health_check.sh       # the health tool
mock_dom.txt          # sample SFF-8472 DOM data (stands in for a physical SFP)
PROJECT1_RUNBOOK.md   # full build + incident walkthrough
```

## 💡 Key takeaways

- A RAID1 array survives a disk failure **degraded** — but has no redundancy until rebuilt, so detection speed matters.
- Optical faults live at **Layer 1**: light levels and endface cleanliness are checked before touching software.
- One exit-code signal turns three manual checks into something monitoring can catch — failures found by alert, not by eye.

---

<sub>Author: Salim Aden · CCNA 200-301 · Network & Linux Infrastructure — Columbus, OH</sub>
