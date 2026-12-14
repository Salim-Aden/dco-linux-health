# Project 1 — Linux Server Health Script (RAID + SMART + Optical)

**Goal:** one script that reports a server's disk-array, disk, and optical health as pass/fail — and prove I can diagnose each part when it breaks.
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

## BUG #1 — Degraded RAID 

### Inject
```bash
sudo mdadm /dev/md0 --fail /dev/loop27
```
### Symptom 
```
md0 : active raid1 loop29[1] loop27[0](F)
      523264 blocks super 1.2 [2/1] [_U]          <-- one U gone
State : clean, degraded   Active Devices : 1   Failed Devices : 1
   0  7  27  -  faulty   /dev/loop27              <-- the bad member
```
### Diagnose 
"`[_U]` = mirror lost a member. `--detail` shows `/dev/loop27` **faulty**, array **degraded** but still serving data off `/dev/loop29`. No redundancy until I rebuild."
### Fix + verify
```bash
sudo mdadm /dev/md0 --remove /dev/loop27     # pull the dead member
sudo mdadm /dev/md0 --add    /dev/loop27     # insert replacement
cat /proc/mdstat                             # recovery = NN% (rebuilding)
# wait for: [2/2] [UU]  and  State: clean, Failed Devices: 0
```

## BUG #2 — Optic below Rx alarm 

### Inject (edit the DOM mock to a dead light level)
```bash
sed -i 's/-3.00 dBm/-20.00 dBm/' mock_dom.txt
```
### Symptom 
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

