#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

# Color definitions
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== เริ่มต้นการติดตั้งระบบสำหรับ Ubuntu 26.04 ===${NC}"

# Check if run as root
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}กรุณารันสคริปต์นี้ในฐานะ root หรือใช้ sudo${NC}"
  exit 1
fi

# 1. Update system package manager
echo "กำลังอัปเดตรายการแพ็คเกจ..."
apt-get update -y

# 2. Install LAMP stack (Apache, PHP, MariaDB)
echo "กำลังติดตั้ง Apache, MariaDB, PHP และ PHP Extensions..."
apt-get install -y apache2 mariadb-server php php-mysqli php-gd php-curl php-mbstring php-xml php-zip unzip git

# 3. Start services
echo "กำลังเปิดใช้งาน Apache และ MariaDB..."
systemctl enable apache2
systemctl start apache2
systemctl enable mariadb
systemctl start mariadb

# 4. Configure Database
DB_NAME="club_game_db"
DB_USER="club_user"
# Generate a random password if not provided
DB_PASS=$(openssl rand -hex 12)

echo -e "${GREEN}กำลังตั้งค่าฐานข้อมูล...${NC}"
echo "ชื่อฐานข้อมูล: $DB_NAME"
echo "ผู้ใช้ฐานข้อมูล: $DB_USER"
echo "รหัสผ่าน: $DB_PASS"

# Create Database and User
mysql -u root -e "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -u root -e "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
mysql -u root -e "GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'localhost';"
mysql -u root -e "FLUSH PRIVILEGES;"

# Import SQL Schema
if [ -f "./club_game_db.sql" ]; then
    echo "กำลังนำเข้าข้อมูลฐานข้อมูล (club_game_db.sql)..."
    mysql -u root "$DB_NAME" < "./club_game_db.sql"
    echo -e "${GREEN}นำเข้าฐานข้อมูลสำเร็จ${NC}"
else
    echo -e "${RED}คำเตือน: ไม่พบไฟล์ club_game_db.sql ในโฟลเดอร์ปัจจุบัน กรุณานำเข้าฐานข้อมูลด้วยตนเองภายหลัง${NC}"
fi

# 5. Setup Project Directory & Permissions
TARGET_DIR="/var/www/html/gmaemini"
echo "กำลังคัดลอกไฟล์โปรเจกต์ไปยัง $TARGET_DIR..."
mkdir -p "$TARGET_DIR"
cp -r ./* "$TARGET_DIR" || true

# Create data and assets folders if not exist
mkdir -p "$TARGET_DIR/data"
mkdir -p "$TARGET_DIR/assets/bingo"
mkdir -p "$TARGET_DIR/assets/seniors"
mkdir -p "$TARGET_DIR/assets/avatar"

# Create .env file
echo "กำลังสร้างไฟล์ .env สำหรับโปรเจกต์..."
cat <<EOF > "$TARGET_DIR/.env"
DB_HOST=127.0.0.1
DB_USER=$DB_USER
DB_PASS=$DB_PASS
DB_NAME=$DB_NAME
EOF

# Set Permissions
echo "กำลังตั้งค่า Permission สำหรับ Web Server..."
chown -R www-data:www-data "$TARGET_DIR"
find "$TARGET_DIR" -type d -exec chmod 775 {} \;
find "$TARGET_DIR" -type f -exec chmod 664 {} \;

echo -e "${GREEN}=== ติดตั้งสำเร็จแล้ว! ===${NC}"
echo -e "คุณสามารถเข้าชมเว็บไซต์ผ่านทางเบราว์เซอร์ได้ที่: http://IP_SERVER/gmaemini"
echo -e "ไฟล์การตั้งค่าฐานข้อมูลถูกบันทึกไว้ที่: $TARGET_DIR/.env"
echo -e "รหัสผ่าน MySQL สำหรับผู้ใช้ '$DB_USER' คือ: ${GREEN}$DB_PASS${NC}"
