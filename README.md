# 🔐 SSH Audit Dashboard

> A beautiful, modern terminal dashboard for SSH security monitoring and login auditing on Linux servers.

![bash](https://img.shields.io/badge/bash-5.0%2B-brightgreen?style=flat-square&logo=gnu-bash&logoColor=white)
![platform](https://img.shields.io/badge/platform-Linux%20%7C%20Ubuntu%20%7C%20Debian%20%7C%20CentOS-blue?style=flat-square&logo=linux&logoColor=white)
![license](https://img.shields.io/badge/license-MIT-orange?style=flat-square)
![version](https://img.shields.io/badge/version-3.0-purple?style=flat-square)

╔══════════════════════════════════════════════╗
║                                              ║
║    ◈  SSH SECURITY AUDIT DASHBOARD  ◈        ║
║         Server Monitor & Threat Report       ║
║                                              ║
╚══════════════════════════════════════════════╝

  ▸ your-server.example.com ◂
  Wednesday, 22 April 2026  ·  05:02:15 UTC

---

## ✨ Features

- **🎨 Modern Terminal UI** — color-coded panels, badges, animated spinner
- **📊 Live Stats Bar** — instant snapshot of logins, failures, and active sessions
- **✅ Successful SSH Logins** — full list with timestamps, users, IPs, ports
- **🚨 Failed Login Attempts** — top attacking IPs and targeted usernames
- **👻 Invalid User Attempts** — catch brute-force probes on non-existent accounts
- **🟢 Live Active Sessions** — who is connected right now and from where
- **📅 Session History** — last 25 sessions with duration (color-coded active vs ended)
- **📊 Login Frequency Chart** — per-user bar chart using `█████░░░` blocks
- **🛡️ Sudo Command History** — every privileged command with timestamp and user
- **🔒 Security Config Checker** — 9 sshd_config checks + Fail2ban + UFW status
- **📦 Log Archive Listing** — see all available historical auth log files
- **💾 Auto-saved Report** — timestamped plain-text `.txt` saved to `$HOME`

---

## 📋 Requirements

| Requirement | Details |
|---|---|
| **OS** | Linux — Ubuntu, Debian, CentOS, RHEL, Rocky Linux |
| **Bash** | 4.0 or newer |
| **Permissions** | `sudo` access required |
| **Auth log path** | `/var/log/auth.log` on Ubuntu/Debian |

> **CentOS / RHEL / Rocky Linux users:** change:
> ```bash
> AUTH_LOG="/var/log/secure"
> ```

---

## 🚀 Quick Install

### Clone and run
```bash
git clone https://github.com/YOUR_USERNAME/ssh-audit-dashboard.git
cd ssh-audit-dashboard
chmod +x ssh_audit.sh
sudo ./ssh_audit.sh
```

### One-liner
```bash
sudo bash <(curl -s https://raw.githubusercontent.com/YOUR_USERNAME/ssh-audit-dashboard/main/ssh_audit.sh)
```

---

## 📤 Output

The script prints a colorful terminal dashboard and also saves a plain-text report like:

```bash
~/ssh_audit_20260422_050215.txt
```

---

## 📁 Repository Structure

```text
ssh-audit-dashboard/
├── ssh_audit.sh
├── README.md
├── LICENSE
└── .gitignore
```

---

## 🤝 Contributing

1. Fork the repo
2. Create a branch
3. Make changes
4. Commit and push
5. Open a Pull Request

---

## 📄 License

MIT License

---

## ⭐ Star this repo

If this tool helped you, star the repo so others can discover it.
