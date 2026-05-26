#!/bin/bash
echo "========== TechCorp Server Health =========="
echo "Services:"
for svc in nginx mysql php7.4-fpm fail2ban ufw; do
    if systemctl is-active --quiet "$svc" 2>/dev/null; then
        echo "  ✅ $svc"
    else
        echo "  ❌ $svc"
    fi
done
echo "--------------------------------------------"
echo "Disk usage:"
df -h /
echo "--------------------------------------------"
echo "Memory usage:"
free -h
echo "--------------------------------------------"
echo "Uptime:"
uptime
echo "============================================"
