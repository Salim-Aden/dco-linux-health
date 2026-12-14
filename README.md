# dco-linux-health — Linux Server Health Check (RAID · SMART · Optical)

A Bash tool and hands-on lab that reports a Linux server's **storage array, disk, and optical/NIC health** as a single pass/fail, then reproduces and resolves two real data-center failure scenarios: a **degraded RAID array** and an **out-of-spec optical link**.

Built as part of a Data Center Technician skills portfolio — focused on Layer-1 to OS diagnostics that physical-infrastructure techs perform daily.

---

## What this demonstrates

| Area | Skill shown |
|---|---|
| **Linux CLI diagnostics** | `mdadm`, `smartctl`, `ethtool`, `/proc/mdstat`, exit-code-driven scripting |
| **Storage / RAID** | Build, degrade, and rebuild a RAID1 mirror; read array state |
| **Optical / Layer-1** | Decode DOM (Digital Optical Monitoring) Rx power against alarm thresholds |
| **Automation** | Collapse three manual checks into one reportable health signal |

## How it works

```mermaid
flowchart LR
    A[health_check.sh] --> B[RAID<br/>mdadm --detail]
    A --> C[SMART<br/>smartctl -H]
    A --> D[Optical<br/>DOM Rx dBm]
    B --> E{All OK?}
    C --> E
    D --> E
    E -->|yes| F[exit 0 — ALL HEALTHY]
    E -->|no| G[exit 1 — ATTENTION NEEDED]
```

RAID is exercised safely on **loopback-backed virtual disks**, so the lab never touches physical storage.

## Usage

```bash
sudo ./health_check.sh [disk] [dom_file]
sudo ./health_check.sh /dev/sda mock_dom.txt
```

Healthy output:
```
[1] RAID (mdadm)      OK   /dev/md0 -> clean
[2] SMART (/dev/sda)  OK   /dev/sda -> PASSED
[3] Optical           OK   Rx -3.00 dBm
RESULT: ALL HEALTHY
```

## Incident labs

### 1. Degraded RAID array
Fail a mirror member (`mdadm --fail`), confirm the degraded state (`[2/1] [_U]`, member `faulty`), then restore redundancy with `--remove` → `--add` and verify the rebuild returns the array to `[UU] clean`.

### 2. Out-of-spec optical link
Drive the transceiver's Rx power below the Loss-of-Signal floor (−18 dBm); the script flags it as an **ALARM** (normal range −2 to −9 dBm). Resolution follows real Layer-1 procedure: read DOM, inspect → clean → inspect the endface, reseat, then replace the optic.

Full walkthrough with expected output: [`PROJECT1_RUNBOOK.md`](PROJECT1_RUNBOOK.md).

## Optical thresholds (SFF-8472 DOM)

| Rx power (dBm) | Verdict |
|---|---|
| −2 to −9 | OK |
| < −9 or > −1 | Warning |
| ≤ −18 (LOS) or ≥ +1 | Alarm |

## Repo layout

```
health_check.sh       # the health tool
mock_dom.txt          # sample SFF-8472 DOM data (stands in for a physical SFP)
PROJECT1_RUNBOOK.md   # full build + incident walkthrough
```

## Key takeaways

- A RAID1 array keeps serving data while **degraded** — but has zero redundancy until rebuilt, so speed of response matters.
- Optical faults are **Layer 1**, not configuration: light levels and endface cleanliness are checked before touching software.
- Turning manual checks into one exit-code signal makes failures catchable by monitoring instead of by eye.
