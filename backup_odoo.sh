#!/bin/bash

# Sozlamalar
DATE=$(date +"%Y%m%d_%H%M")
DB_NAME="some_db"          # Masalan: travelwithtaewoong
ODOO_DATA_DIR="/home/projects/some_project/data/filestore/$DB_NAME"  # filestore yo'li
BACKUP_DIR="/backups"
TELEGRAM_BOT_TOKEN="xxxxxxxxxxxxxxxxxxxxxxxxxxx"   # your telegram bot toke
TELEGRAM_CHAT_ID="xxxxxxxxxxx"   # your group chat ID, remember you should add and promote to admin your bot to this group

# Papkani yaratish
mkdir -p "$BACKUP_DIR/$DATE"

# 1. PostgreSQL dump
docker exec -t some_db pg_dump -U odoo -d "$DB_NAME" > "$BACKUP_DIR/$DATE/${DB_NAME}.sql"

# 2. Filestore nusxasini olish
cp -r "$ODOO_DATA_DIR" "$BACKUP_DIR/$DATE/filestore/"

# 3. Arxivlash
cd "$BACKUP_DIR" || exit 1
tar -czf "${DB_NAME}_backup_$DATE.tar.gz" "$DATE"

ARCHIVE="${DB_NAME}_backup_${DATE}.tar.gz"
ARCHIVE_PATH="$BACKUP_DIR/$ARCHIVE"

# 4. Hajmni tekshirish va kerak bo'lsa split qilish
if [ -f "$ARCHIVE_PATH" ]; then
    FILE_SIZE=$(stat -c%s "$ARCHIVE_PATH")
    MAX_SIZE=$((50 * 1024 * 1024))  # 50 MB in bytes

    if [ "$FILE_SIZE" -le "$MAX_SIZE" ]; then
        # Kichik fayl — to'g'ridan-to'g'ri yuborish
        curl -F document=@"$ARCHIVE_PATH" \
             -F caption="✅ Backup: $DB_NAME\n📅 $DATE\n📏 $(($FILE_SIZE / 1024 / 1024)) MB" \
             "https://api.telegram.org/bot$TELEGRAM_BOT_TOKEN/sendDocument?chat_id=$TELEGRAM_CHAT_ID"
    else
        # Katta fayl — bo'laklarga ajratish
        echo "Fayl $((FILE_SIZE / 1024 / 1024)) MB — 45MB lik qismlarga bo'linmoqda..."
        split -b 45M "$ARCHIVE_PATH" "$BACKUP_DIR/${ARCHIVE}.part_"

        for part in "$BACKUP_DIR/${ARCHIVE}.part_"*; do
            if [ -f "$part" ]; then
                curl -F document=@"$part" \
                     -F caption="$(basename "$part")" \
                     "https://api.telegram.org/bot$TELEGRAM_BOT_TOKEN/sendDocument?chat_id=$TELEGRAM_CHAT_ID"
                sleep 2
            fi
        done
	# Yakuniy xabar — F AQAT -d BILAN!
        curl -s -X POST "https://api.telegram.org/bot$TELEGRAM_BOT_TOKEN/sendMessage" \
             -d "chat_id=$TELEGRAM_CHAT_ID" \
	     -d "text=✅ Backup yakunlandi. 📦 $ARCHIVE 📤 $PART_COUNT ta qism yuborildi. 📏 $(($FILE_SIZE / 1024 / 1024)) MB"

        # Bo'laklardan keyin asl arxivni o'chirish (ixtiyoriy)
        rm -f "$ARCHIVE_PATH"
    fi
else
    echo "Xato: Arxiv yaratilmadi: $ARCHIVE_PATH"
    exit 1
fi

# 5. Eski backuplarni tozalash (7 kun)
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +7 -delete
find "$BACKUP_DIR" -name "*.part_*" -mtime +7 -delete
find "$BACKUP_DIR" -type d -name "20[0-9][0-9][0-1][0-9][0-3][0-9]_[0-2][0-9][0-5][0-9]" -mtime +7 -exec rm -rf {} + 2>/dev/null
