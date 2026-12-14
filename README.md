# Linux Server Health Check

> **One command reports a server's RAID, disk (SMART), and optical-link health as pass/fail — with two reproduced data-center failures, diagnosed and fixed.**

![Bash](https://img.shields.io/badge/Bash-4EAA25?logo=gnubash&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?logo=linux&logoColor=black)
![RAID](https://img.shields.io/badge/RAID-mdadm-informational)
![Layer 1](https://img.shields.io/badge/Layer--1-Fiber%2FOptical-blue)

```text
[1] RAID (mdadm)      OK   /dev/md0 -> clean
[2] SMART (/dev/sda)  OK   /dev/sda -> PASSED
[3] Optical           OK   Rx -3.00 dBm
RESULT: ALL HEALTHY
```

## 🔧 Incident labs

| Failure injected | Diagnosis → Fix |
|---|---|
| **Degraded RAID1** | `mdadm` shows `[_U]` → identify faulty member → `--remove` / `--add` → rebuild to `[UU]` |
| **Optical Rx below LOS** | Rx `-20 dBm` (alarm) → `ethtool -m` DOM read → inspect / clean / reseat → swap optic |

## ▶️ Run
```bash
sudo ./health_check.sh /dev/sda mock_dom.txt
```

## 🧩 Stack
`Bash` · `mdadm` · `smartctl` · `ethtool` (SFF-8472 DOM) · exit-code health signaling · loopback RAID sandbox

📖 Full walkthrough → [`PROJECT1_RUNBOOK.md`](PROJECT1_RUNBOOK.md)

<sub>Salim Aden — Network & Data Center Infrastructure · Columbus, OH</sub>
