# Project 1 — Linux Server Health Script (RAID + SMART + Optical)

**Goal:** one script that reports a server's disk-array, disk, and optical health as pass/fail — and prove I can diagnose each part when it breaks.
**Covers:** Google (Linux CLI) · Microsoft (optical L1) · Amazon (RAID) · L4 "Invent & Simplify" (automation).
**Repo files:** `health_check.sh`, `mock_dom.txt`, this runbook.

---

## 0. The sandbox (safe on a bare-metal host)
RAID is practiced on **loopback files** — it cannot touch real disks.
```bash
sudo apt-get install -y mdadm
mkdir -p ~/dco-p1-lab && cd ~/dco-p1-lab
for d in disk1 disk2; do truncate -s 512M $d.img; done
L1=$(sudo losetup --find --show disk1.img)
L2=$(sudo losetup --find --show disk2.img)
yes | sudo mdadm --create /dev/md0 --level=1 --raid-devices=2 $L1 $L2 --metadata=1.2 --run
```

## 1. Read the HEALTHY baseline
```bash
cat /proc/mdstat
sudo mdadm --detail /dev/md0
```
Healthy signs:
- `/proc/mdstat` → `[2/2] [UU]`  (2 of 2 devices, both Up)
- `--detail` → `State : clean` · `Active Devices : 2` · `Failed Devices : 0`
- `resync` on first create is NORMAL (initial mirror copy), not a fault.

## 2. The script
`health_check.sh` checks three things and sets exit code 0 (healthy) / 1 (attention):
- **RAID:** `mdadm --detail` per `/dev/md*` → flags `degraded` or Failed>0
- **SMART:** `smartctl -H /dev/sda` → must say `PASSED`
- **Optical:** parses Rx dBm from a DOM source, thresholds: ALARM ≤ -18 (LOS) or ≥ +1 · WARN < -9 or > -1 · else OK

Run it:
```bash
cd ~/dco-linux-health
sudo ./health_check.sh /dev/sda mock_dom.txt     # -> RESULT: ALL HEALTHY
```

---

## BUG #1 — Degraded RAID (STORY 1)

### Inject
```bash
sudo mdadm /dev/md0 --fail /dev/loop27
```
### Symptom (answer key)
```
md0 : active raid1 loop29[1] loop27[0](F)
      523264 blocks super 1.2 [2/1] [_U]          <-- one U gone
State : clean, degraded   Active Devices : 1   Failed Devices : 1
   0  7  27  -  faulty   /dev/loop27              <-- the bad member
```
### Diagnose (what I say out loud)
"`[_U]` = mirror lost a member. `--detail` shows `/dev/loop27` **faulty**, array **degraded** but still serving data off `/dev/loop29`. No redundancy until I rebuild."
### Fix + verify
```bash
sudo mdadm /dev/md0 --remove /dev/loop27     # pull the dead member
sudo mdadm /dev/md0 --add    /dev/loop27     # insert replacement
cat /proc/mdstat                             # recovery = NN% (rebuilding)
# wait for: [2/2] [UU]  and  State: clean, Failed Devices: 0
```

## BUG #2 — Optic below Rx alarm (STORY 2)

### Inject (edit the DOM mock to a dead light level)
```bash
sed -i 's/-3.00 dBm/-20.00 dBm/' mock_dom.txt
```
### Symptom (answer key)
```
[3] Optical (Rx power)
  FAIL mock_dom.txt (mock) -> Rx -20.00 dBm (ALARM / possible LOS)
RESULT: ATTENTION NEEDED        (exit code 1)
```
### Diagnose
"Rx -20 dBm is below the ~-18 LOS floor (normal is -2 to -9). That's not a config problem — it's Layer 1: failing/dirty optic or fiber. Real-world order: `ethtool -m <if>` to read DOM, then **inspect → clean → inspect** the endface, reseat, then swap the transceiver."
### Fix + verify
```bash
sed -i 's/-20.00 dBm/-3.00 dBm/' mock_dom.txt   # (= cleaned/replaced optic)
sudo ./health_check.sh /dev/sda mock_dom.txt    # -> ALL HEALTHY
```

---

## STAR stories (fill Action/Result in YOUR words, <2 min each)

**Story 1 — Degraded RAID (Ownership / Dive Deep)**
- S: Health check flagged `md0` degraded — a mirror member went faulty.
- T: Restore redundancy without data loss.
- A: Confirmed with `/proc/mdstat` (`[_U]`) and `mdadm --detail` (loop27 faulty); hot-removed it, added a replacement, watched the rebuild to `[UU]`.
- R: Array back to clean/redundant, zero downtime; scripted the check so it's caught automatically next time.

**Story 2 — Dead optic / Rx alarm (Insist on Highest Standards)**
- S: Script flagged NIC Rx power at -20 dBm — below the LOS floor.
- T: Decide if it's config or Layer 1, and restore the link.
- A: Read DOM via `ethtool -m`, saw Rx past the alarm threshold; followed inspect→clean→inspect, reseated, then swapped the transceiver.
- R: Rx back in the -2..-9 normal range, link clean; added the threshold check to the script.

---

## Anki cards (make in YOUR words)
- `/proc/mdstat`: `[UU]` vs `[U_]` meaning
- Initial resync vs post-failure rebuild — difference
- `mdadm --detail` fields: State, Active/Failed Devices
- `mdadm --fail` / `--remove` / `--add` sequence
- SMART: `smartctl -H`; attributes Reallocated_Sector_Ct, Current_Pending_Sector, Temperature
- Optical: 5 DOM params; Rx normal -2..-9 dBm, LOS < -18; `ethtool -m`, `ethtool -S` (drops)
- Fiber L1 order: inspect → clean → inspect → reseat → swap
- RAID levels: 0/1/5/6/10 one-liners

## Feynman self-check (say out loud; stuck = reread)
1. Walk the full degraded-RAID fix from symptom to `[UU]`.
2. Rx is -20 dBm — config or hardware? How do you know, and what's your order of action?
3. Why does RAID1 keep serving data while degraded?

## Teardown (when done)
```bash
sudo mdadm --stop /dev/md0
sudo losetup -D
rm -f ~/dco-p1-lab/disk1.img ~/dco-p1-lab/disk2.img
```
