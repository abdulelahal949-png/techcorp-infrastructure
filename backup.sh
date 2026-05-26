#!/bin/bash
BACKUP_DIR="/backup/techcorp/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
tar -czf "$BACKUP_DIR/web.tar.gz" -C / var/www/techcorp 2>/dev/null
if [ -f /root/.my.cnf ]; then
    mysqldump --defaults-file=/root/.my.cnf techcorp_db > "$BACKUP_DIR/db.sql" 2>/dev/null && gzip "$BACKUP_DIR/db.sql"
fi
find /backup/techcorp -type d -mtime +7 -exec rm -rf {} \;
echo "$(date) - Backup saved to $BACKUP_DIR" >> /var/log/techcorp-backup.log
echo "Backup completed: $BACKUP_DIR"
