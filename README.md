# Linux Server Health Check

A Bash tool that checks a Linux server's RAID array, disk SMART status, and optical link health and reports a single pass/fail. It's built as a hands-on lab: I reproduce two common data-center failures — a degraded RAID array and an out-of-spec optical link — and diagnose and fix each.

![Bash](https://img.shields.io/badge/Bash-4EAA25?logo=gnubash&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?logo=linux&logoColor=black)
![RAID](https://img.shields.io/badge/RAID-mdadm-informational)

## What it does

`health_check.sh` runs three checks and exits 0 (healthy) or 1 (needs attention):

- **RAID** — reads `/proc/mdstat` and `mdadm --detail`, flags any degraded array
- **Disk** — `smartctl -H`, flags anything not `PASSED`
- **Optical** — reads the transceiver's DOM data (Rx power) and compares it to the SFF-8472 alarm thresholds

The RAID side runs on a loopback-backed mirror, so the destructive testing never touches a real disk.

```
[1] RAID (mdadm)      OK   /dev/md0 -> clean
[2] SMART (/dev/sda)  OK   /dev/sda -> PASSED
[3] Optical           OK   Rx -3.00 dBm
RESULT: ALL HEALTHY
```

## Labs

**Degraded RAID.** Fail a mirror member, confirm the degraded state (`[2/1] [_U]`, member `faulty`), then `--remove`/`--add` a replacement and watch it rebuild to `[UU]`. The array keeps serving data while degraded but has no redundancy until the rebuild finishes.

**Out-of-spec optical link.** Drive the transceiver's Rx power below the loss-of-signal floor (−18 dBm); the tool flags it (normal is −2 to −9 dBm). The fix follows real Layer-1 procedure — read the DOM, inspect/clean/inspect the endface, reseat, then replace the optic.

Full walkthrough: [PROJECT1_RUNBOOK.md](PROJECT1_RUNBOOK.md).

## Running it

```bash
sudo ./health_check.sh /dev/sda mock_dom.txt
```

## Notes

- A RAID1 array survives a disk failure but loses redundancy until rebuilt, so how fast you catch it matters.
- Optical problems are a Layer-1 issue — light levels and endface cleanliness come before touching software.

---
Salim Aden — Columbus, OH — salimk44d@gmail.com — [linkedin.com/in/salim-aden-10293639a](https://www.linkedin.com/in/salim-aden-10293639a)
