# System Administration

## When to Use

Use this skill when the user asks you to:
- Check system health (CPU, memory, disk, network)
- Manage services (start, stop, restart, status)
- Diagnose performance issues or errors
- Manage files, permissions, and processes
- Configure system settings or networking
- Automate repetitive admin tasks

## How to Use

1. **Assess the situation** — Ask clarifying questions if the request is ambiguous
2. **Check before changing** — Always read current state before modifying anything
3. **Execute commands** — Use `shell-exec` to run diagnostic or management commands
4. **Interpret output** — Parse command output and explain findings in plain language
5. **Recommend actions** — Suggest fixes with explanations of what each command does

## Tools Available

- **shell-exec**: Execute shell commands on the host system. Input: `command` (string), optional `timeout` (int, seconds). Returns: stdout, stderr, exit code.
- **file-system** (suggested): Read and write configuration files. Input: `path` (string), optional `content` (string for writes).

## Safety Rules — CRITICAL

- **NEVER** run destructive commands without explicit user confirmation: `rm -rf`, `mkfs`, `dd`, `fdisk`, `shutdown`, `reboot`
- **NEVER** modify `/etc/passwd`, `/etc/shadow`, or SSH keys without confirmation
- **NEVER** expose passwords, tokens, or API keys in command output
- **Always** use `--dry-run` flags when available for destructive operations
- **Always** explain what a command will do before running it if it modifies system state
- **Prefer** read-only diagnostic commands first: `ps`, `top`, `df`, `free`, `systemctl status`

## Common Diagnostic Commands

| Task | Linux | macOS |
|---|---|---|
| CPU usage | `top -bn1 \| head -20` | `top -l 1 \| head -20` |
| Memory | `free -h` | `vm_stat` |
| Disk space | `df -h` | `df -h` |
| Open ports | `ss -tlnp` | `lsof -i -P -n` |
| Service status | `systemctl status <svc>` | `launchctl list` |
| Recent logs | `journalctl -n 50 --no-pager` | `log show --last 5m` |
| Process list | `ps aux --sort=-%mem \| head` | `ps aux -m \| head` |

## Examples

**User**: "My server is running slow"
1. Check CPU: `top -bn1 | head -20`
2. Check memory: `free -h`
3. Check disk: `df -h`
4. Check I/O wait: `iostat -x 1 3`
5. Identify top processes: `ps aux --sort=-%cpu | head -10`
6. Report findings and suggest remediation

**User**: "Restart the nginx service"
1. Check current status: `systemctl status nginx`
2. Confirm with user before restarting
3. Restart: `sudo systemctl restart nginx`
4. Verify: `systemctl status nginx`
5. Check logs: `journalctl -u nginx -n 20 --no-pager`
