[# 🏢 TechCorp Infrastructure

[![Ubuntu](https://img.shields.io/badge/Ubuntu-20.04%20%7C%2022.04-orange?logo=ubuntu)](https://ubuntu.com)
[![Nginx](https://img.shields.io/badge/Nginx-1.18+-green?logo=nginx)](https://nginx.com)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-blue?logo=mysql)](https://mysql.com)
[![PHP](https://img.shields.io/badge/PHP-7.4-purple?logo=php)](https://php.net)
[![License](https://img.shields.io/badge/License-MIT-yellow)](LICENSE)

> **Automated production-ready web server setup on Ubuntu**  
> Nginx + PHP-FPM + MySQL + Security Hardening + Automated Backups

---

## 📖 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Requirements](#requirements)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Detailed Deployment Steps](#detailed-deployment-steps)
- [Post-Installation](#post-installation)
- [Troubleshooting](#troubleshooting)
- [Screenshots](#screenshots)
- [Future Improvements](#future-improvements)
- [License](#license)

---

## 🧭 Overview

**TechCorp Infrastructure** is a complete, automated solution to turn a fresh Ubuntu Server into a hardened, production-ready LEMP stack (Linux, Nginx, MySQL, PHP). It was built from scratch in a home lab environment (Kali Linux + Ubuntu Server on VirtualBox) and is designed to be:

- **Reproducible** – Run one script, get the same result every time.
- **Secure** – SSH key-only authentication, UFW firewall, Fail2Ban, MySQL secured.
- **Observable** – Built‑in monitoring and daily automated backups.
- **Documented** – Step‑by‑step explanation for learning and auditing.

This project showcases real‑world Linux system administration, security hardening, and automation skills.

---

## ✨ Features

| Category | Details |
|----------|---------|
| **Web Server** | Nginx 1.18+ with PHP-FPM (dynamic PHP version detection) |
| **Database** | MySQL 8.0 – secure root password + dedicated `techcorp_app` user (no password, localhost only) |
| **Security** | UFW firewall (ports 22,80,443 only), Fail2Ban for SSH, SSH root & password login disabled |
| **Backups** | Daily cron job (2:00 AM) – website files + database, 7‑day retention |
| **Monitoring** | Script `monitor.sh` – service health, disk, memory, uptime |
| **Automation** | Single `deploy.sh` script – updates, installs, configures everything |
| **Documentation** | Complete README, screenshots, troubleshooting guide |

---

## 📋 Requirements

- **Ubuntu Server** 20.04 or 22.04 (fresh install recommended)
- **Root or sudo access**
- **Internet connection** (to download packages)
- **SSH key pair** (recommended for password‑less login)

> The script was developed and tested on Ubuntu 20.04 LTS (Focal Fossa) with PHP 7.4. It also works on 22.04.

---

## 🚀 Quick Start

### 1️⃣ Clone or copy the project

```bash
git clone https://github.com/your-username/techcorp-infrastructure.git
cd techcorp-infrastructure
](https://github.com/abdulelahal949-png/techcorp-infrastructure.git)
