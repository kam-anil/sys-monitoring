# sys-monitoring

A single, dependency-light Bash script that snapshots CPU, memory, disk, load, top processes, and network state for the local machine **and** any number of remote hosts over SSH — no agents, no daemons, just one script you can run ad hoc or drop into cron.

![Bash](https://img.shields.io/badge/Bash-4%2B-4EAA25?logo=gnubash&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Linux-FCC624?logo=linux&logoColor=black)
![SSH](https://img.shields.io/badge/Remote-SSH%20key--based-blue?logo=openssh&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

## What it collects

For the local host and every host listed in the hosts file:

| Category | Details |
|---|---|
| **Uptime** | Boot time, logged-in users, 1/5/15-min load averages |
| **CPU** | Model, core count, current usage %, top 5 processes by CPU |
| **Memory** | Used/free/available (human-readable), swap, usage %, top 5 processes by memory |
| **Disk** | Per-filesystem size/used/available/use% (excludes `tmpfs`, `cdrom`, loop devices) |
| **Load average** | Raw `/proc/loadavg` (1/5/15-min + running/total processes) |
| **Network** | Interface names, state, assigned IPs (`ip -br addr`) |
| **Disk I/O** *(optional)* | `iostat -x` output, only if `sysstat` is installed |

Output is color-coded (green = success, red = failure, yellow = info) and clearly sectioned per host, so a run against several servers is easy to scan or grep.

## Repository layout

| File | Purpose |
|---|---|
| `system_performance.sh` | The monitoring script — collects and prints metrics for local + remote hosts |
| `remote_hosts.txt` | Template for the list of remote hosts to poll (`user@host` per line, `#` for comments) |
| `system_performance_documentation.txt` | Line-by-line breakdown of every command in the script, plus troubleshooting notes |

## Requirements

- Bash and standard GNU/Linux utilities: `top`, `free`, `df`, `ps`, `ip`, `awk`, `grep`
- `sysstat` (optional) if you want the disk I/O section — `iostat` is skipped silently if it's not installed
- For remote hosts: SSH key-based access (the script connects with `-o BatchMode=yes`, so it will **not** prompt for a password — key auth must already be set up)

## Installation

```bash
git clone git@github.com:kam-anil/sys-monitoring.git
cd sys-monitoring
chmod +x system_performance.sh
```

## Usage

### Local-only monitoring

```bash
./system_performance.sh
```

Runs metrics for `localhost` only — this always happens regardless of remote configuration.

### Local + remote monitoring

The script looks for a hosts file at **`$HOME/remote_hosts.txt`** (not the copy in this repo — that copy is just a template). Copy it into place and edit it:

```bash
cp remote_hosts.txt ~/remote_hosts.txt
```

```
# One host per line, as user@hostname or user@ip. Lines starting with # are ignored.
deploy@web1.example.com
admin@192.168.1.100
```

Make sure key-based SSH auth works to each host first (`ssh-copy-id user@host`), then run:

```bash
./system_performance.sh
```

Each remote host reports `[SUCCESS]` or `[ERROR]` based on whether the SSH connection and metric collection succeeded.

### Save a report to file

```bash
./system_performance.sh > "report_$(date +%Y%m%d_%H%M%S).txt"
```

### Run on a schedule (cron)

```cron
# Hourly, appended to a running log
0 * * * * /path/to/system_performance.sh >> /home/anil/logs/performance.log 2>&1

# Every 6 hours, one file per run
0 */6 * * * /path/to/system_performance.sh > /home/anil/logs/perf_$(date +\%Y\%m\%d_\%H\%M).txt 2>&1
```

## Troubleshooting

| Symptom | Fix |
|---|---|
| `Permission denied` running the script | `chmod +x system_performance.sh` |
| `[ERROR] Failed to gather metrics from <host>` | Confirm SSH key auth works non-interactively: `ssh -o BatchMode=yes user@host echo ok`. Check firewall/port 22 and that the entry in `remote_hosts.txt` is correct. |
| `command not found: iostat` | Install `sysstat` (`apt install sysstat` / `yum install sysstat`) — otherwise this section is skipped automatically, which is expected |
| Remote host connects but prints nothing | Verify `bash` is present on the remote system and that core utilities are on its `PATH` |
| Literal `^[[0;31m` in output instead of colors | Your terminal/pager isn't interpreting ANSI codes — view with a standard terminal, not `cat` through a non-ANSI pipe |
| `[INFO] No remote hosts file found` | Expected if you haven't created `~/remote_hosts.txt` yet — local-only monitoring still works |

See `system_performance_documentation.txt` for a full line-by-line explanation of every command the script runs.

## Security notes

- Remote connections use `BatchMode=yes` (no password fallback) — access is entirely gated by SSH key auth, so treat host access the same as you would any other SSH key deployment.
- The script only reads system state (`/proc`, `top`, `free`, `df`, `ps`, `ip`) — it makes no changes to any host it runs against.
- `remote_hosts.txt` in this repo is a template with placeholder examples only; your real `~/remote_hosts.txt` (with actual hostnames) is expected to live outside the repo and should not be committed if it contains internal hostnames/IPs.

## License

MIT — see [LICENSE](LICENSE) (add one if you intend to keep this public and reusable).
