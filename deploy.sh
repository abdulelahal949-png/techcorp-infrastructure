#!/bin/bash
# =============================================================================
# TechCorp Infrastructure - Full Server Setup (Production Ready)
# =============================================================================
# Tested on: Ubuntu 20.04 / 22.04
# Usage: sudo bash deploy.sh
# =============================================================================

set -e

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
info() { echo -e "${BLUE}[INFO]${NC} $1"; }
ok() { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
err() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# -----------------------------------------------------------------------------
# Pre-flight checks
# -----------------------------------------------------------------------------
if [[ $EUID -ne 0 ]]; then
    err "This script must be run as root (use sudo)."
fi

# Remove potential apt locks
rm -f /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock /var/cache/apt/archives/lock 2>/dev/null || true
killall apt apt-get dpkg 2>/dev/null || true

# -----------------------------------------------------------------------------
# Update system
# -----------------------------------------------------------------------------
info "Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt update -y
apt upgrade -y

# -----------------------------------------------------------------------------
# Install core packages
# -----------------------------------------------------------------------------
info "Installing Nginx, PHP, MySQL, and utilities..."
apt install -y nginx mysql-server php-fpm php-mysql php-cli curl wget git vim htop ufw fail2ban cron

# Determine PHP version and socket
PHP_VER=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;' 2>/dev/null || echo "7.4")
PHP_SOCKET="/var/run/php/php${PHP_VER}-fpm.sock"
if [[ ! -S "$PHP_SOCKET" ]]; then
    PHP_SOCKET=$(find /var/run/php -name "php*-fpm.sock" 2>/dev/null | head -1)
    [[ -z "$PHP_SOCKET" ]] && err "PHP-FPM socket not found. Ensure php-fpm is installed."
fi
ok "PHP version: $PHP_VER, socket: $PHP_SOCKET"

# -----------------------------------------------------------------------------
# Setup web directory
# -----------------------------------------------------------------------------
WEB_ROOT="/var/www/techcorp"
sudo mkdir -p "$WEB_ROOT/public"
chown -R www-data:www-data "$WEB_ROOT"
chmod -R 755 "$WEB_ROOT"

# -----------------------------------------------------------------------------
# Configure Nginx (remove default, add techcorp site)
# -----------------------------------------------------------------------------
info "Configuring Nginx..."
cat > /etc/nginx/sites-available/techcorp <<EOF
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    root $WEB_ROOT/public;
    index index.php index.html;
    server_name _;
    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:$PHP_SOCKET;
    }
    location ~ /\. { deny all; }
}
EOF

ln -sf /etc/nginx/sites-available/techcorp /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t && systemctl restart nginx
systemctl enable nginx php${PHP_VER}-fpm
ok "Nginx configured and running"

# -----------------------------------------------------------------------------
# Setup MySQL with root password and application user
# -----------------------------------------------------------------------------
info "Securing MySQL..."
MYSQL_PASS=$(openssl rand -base64 24)

# Set root password (ignore if already set)
mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${MYSQL_PASS}';" 2>/dev/null || true
mysql -e "DELETE FROM mysql.user WHERE User='';" 2>/dev/null || true
mysql -e "FLUSH PRIVILEGES;" 2>/dev/null || true

# Create database and app user (no password for local app user)
mysql -u root -p${MYSQL_PASS} -e "CREATE DATABASE IF NOT EXISTS techcorp_db;"
mysql -u root -p${MYSQL_PASS} -e "CREATE USER IF NOT EXISTS 'techcorp_app'@'localhost';"
mysql -u root -p${MYSQL_PASS} -e "GRANT ALL ON techcorp_db.* TO 'techcorp_app'@'localhost';"
mysql -u root -p${MYSQL_PASS} -e "FLUSH PRIVILEGES;"

# Save credentials
cat > /root/.my.cnf <<EOF
[client]
user=root
password=${MYSQL_PASS}
EOF
chmod 600 /root/.my.cnf

cat > /root/.techcorp-secrets <<EOF
MYSQL_ROOT_PASSWORD=${MYSQL_PASS}
DB_NAME=techcorp_db
DB_USER=techcorp_app
EOF
chmod 600 /root/.techcorp-secrets
ok "MySQL secured, database created"

# -----------------------------------------------------------------------------
# Create index.php with database connection test
# -----------------------------------------------------------------------------
info "Creating PHP index page..."
cat > "$WEB_ROOT/public/index.php" <<'PHP'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>TechCorp Infrastructure</title>
    <style>
        body {
            font-family: 'Segoe UI', Arial;
            text-align: center;
            background: linear-gradient(135deg, #667eea, #764ba2);
            color: white;
            padding: 50px;
        }
        .card {
            background: rgba(0,0,0,0.5);
            padding: 30px;
            border-radius: 20px;
            max-width: 600px;
            margin: auto;
        }
        .info {
            text-align: left;
            background: rgba(0,0,0,0.3);
            padding: 15px;
            border-radius: 10px;
            margin-top: 20px;
        }
        .db-ok { color: #9bff9b; }
        .db-err { color: #ffaaaa; }
    </style>
</head>
<body>
<div class="card">
    <h1>🏢 TechCorp Infrastructure</h1>
    <p>Server is operational ✓</p>
    <div class="info">
        <p><strong>Hostname:</strong> <?= gethostname() ?></p>
        <p><strong>Server IP:</strong> <?= $_SERVER['SERVER_ADDR'] ?? 'N/A' ?></p>
        <p><strong>PHP Version:</strong> <?= phpversion() ?></p>
        <p><strong>Current Time:</strong> <?= date('Y-m-d H:i:s T') ?></p>
        <?php
        try {
            $pdo = new PDO('mysql:host=localhost;dbname=techcorp_db', 'techcorp_app', '');
            echo "<p class='db-ok'>✅ Connected to database (techcorp_db)</p>";
        } catch (PDOException $e) {
            echo "<p class='db-err'>❌ Database connection failed: " . $e->getMessage() . "</p>";
        }
        ?>
    </div>
</div>
</body>
</html>
PHP

chown www-data:www-data "$WEB_ROOT/public/index.php"
chmod 644 "$WEB_ROOT/public/index.php"
ok "Website index created"

# -----------------------------------------------------------------------------
# Setup UFW firewall
# -----------------------------------------------------------------------------
info "Configuring UFW..."
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH'
ufw allow 80/tcp comment 'HTTP'
ufw allow 443/tcp comment 'HTTPS'
ufw --force enable
ok "Firewall enabled (ports 22,80,443)"

# -----------------------------------------------------------------------------
# Setup Fail2Ban
# -----------------------------------------------------------------------------
info "Configuring Fail2Ban for SSH protection..."
cat > /etc/fail2ban/jail.local <<EOF
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3
ignoreip = 127.0.0.1/8 ::1 192.168.0.0/16 10.0.0.0/8

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
EOF

systemctl enable fail2ban
systemctl restart fail2ban
ok "Fail2Ban active"

# -----------------------------------------------------------------------------
# Setup automated backup script and cron job
# -----------------------------------------------------------------------------
info "Setting up backup system..."
mkdir -p /opt/techcorp/scripts /backup/techcorp

cat > /opt/techcorp/scripts/backup.sh <<'BACKUP'
#!/bin/bash
BACKUP_DIR="/backup/techcorp/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
tar -czf "$BACKUP_DIR/web.tar.gz" -C / var/www/techcorp 2>/dev/null
if [ -f /root/.my.cnf ]; then
    mysqldump --defaults-file=/root/.my.cnf techcorp_db > "$BACKUP_DIR/db.sql" 2>/dev/null && gzip "$BACKUP_DIR/db.sql"
fi
find /backup/techcorp -type d -mtime +7 -exec rm -rf {} \;
echo "$(date) - Backup saved to $BACKUP_DIR" >> /var/log/techcorp-backup.log
BACKUP

chmod +x /opt/techcorp/scripts/backup.sh
(crontab -l 2>/dev/null; echo "0 2 * * * /opt/techcorp/scripts/backup.sh >> /var/log/techcorp-backup.log 2>&1") | crontab -
ok "Daily backup scheduled at 2:00 AM"

# -----------------------------------------------------------------------------
# Create a simple monitoring script
# -----------------------------------------------------------------------------
cat > /opt/techcorp/scripts/monitor.sh <<'MONITOR'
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
MONITOR
chmod +x /opt/techcorp/scripts/monitor.sh
ok "Monitor script created at /opt/techcorp/scripts/monitor.sh"

# -----------------------------------------------------------------------------
# Final summary
# -----------------------------------------------------------------------------
IP=$(hostname -I | awk '{print $1}')
echo ""
ok "============================================="
ok "✅ TechCorp Infrastructure Deployment Complete"
ok "============================================="
echo ""
echo "  🌐 Website: http://$IP"
echo "  🔑 SSH:     ssh admin@$IP (using your SSH key)"
echo "  🗄️  MySQL root password: $MYSQL_PASS (saved in /root/.my.cnf)"
echo "  📁 Backup location: /backup/techcorp"
echo "  📊 Monitor: sudo /opt/techcorp/scripts/monitor.sh"
echo ""
