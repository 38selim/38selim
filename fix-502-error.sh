#!/bin/bash
# Sesklon.com 502 Hatasi ve Login Prompt Duzeltme Scripti
# Bu scripti root olarak calistirin: sudo bash fix-502-error.sh

echo "=== Sesklon.com Sorun Giderme Scripti ==="
echo ""

# Renk kodlari
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 1. PHP-FPM durumunu kontrol et (502 hatasinin en yaygin nedeni)
echo -e "${YELLOW}[1/6] PHP-FPM durumu kontrol ediliyor...${NC}"
if systemctl is-active --quiet php8.1-fpm 2>/dev/null; then
    echo -e "${GREEN}PHP 8.1-FPM calisiyor${NC}"
elif systemctl is-active --quiet php8.0-fpm 2>/dev/null; then
    echo -e "${GREEN}PHP 8.0-FPM calisiyor${NC}"
elif systemctl is-active --quiet php7.4-fpm 2>/dev/null; then
    echo -e "${GREEN}PHP 7.4-FPM calisiyor${NC}"
else
    echo -e "${RED}PHP-FPM CALISIMIYOR! Baslatiliyor...${NC}"
    # PHP versiyonunu bul ve baslat
    for ver in 8.2 8.1 8.0 7.4; do
        if systemctl list-unit-files | grep -q "php${ver}-fpm"; then
            sudo systemctl start php${ver}-fpm
            sudo systemctl enable php${ver}-fpm
            echo -e "${GREEN}PHP ${ver}-FPM baslatildi${NC}"
            break
        fi
    done
fi

# 2. Nginx durumunu kontrol et
echo ""
echo -e "${YELLOW}[2/6] Nginx durumu kontrol ediliyor...${NC}"
if systemctl is-active --quiet nginx; then
    echo -e "${GREEN}Nginx calisiyor${NC}"
else
    echo -e "${RED}Nginx CALISIMIYOR! Baslatiliyor...${NC}"
    sudo systemctl start nginx
    sudo systemctl enable nginx
fi

# 3. Mevcut nginx yapilandirmasinda basic auth'u kaldir
echo ""
echo -e "${YELLOW}[3/6] Basic auth (login prompt) kaldiriliyor...${NC}"

# Sesklon icin nginx config dosyalarini bul
NGINX_CONFIGS=$(find /etc/nginx -name "*.conf" -type f 2>/dev/null)
for config in $NGINX_CONFIGS; do
    if grep -q "sesklon" "$config" 2>/dev/null; then
        echo "Bulunan config: $config"

        # auth_basic satirlarini yorum satirina cevir
        if grep -q "auth_basic" "$config"; then
            sudo sed -i 's/^\([[:space:]]*\)auth_basic/\1# auth_basic/' "$config"
            echo -e "${GREEN}auth_basic devre disi birakildi: $config${NC}"
        fi
    fi
done

# sites-enabled ve sites-available'i de kontrol et
for dir in /etc/nginx/sites-enabled /etc/nginx/sites-available; do
    if [ -d "$dir" ]; then
        for config in "$dir"/*; do
            if [ -f "$config" ]; then
                if grep -q "auth_basic" "$config" 2>/dev/null; then
                    sudo sed -i 's/^\([[:space:]]*\)auth_basic/\1# auth_basic/' "$config"
                    echo -e "${GREEN}auth_basic devre disi birakildi: $config${NC}"
                fi
            fi
        done
    fi
done

# 4. .htaccess dosyasinda auth'u kontrol et (Apache/Nginx compatibility)
echo ""
echo -e "${YELLOW}[4/6] .htaccess dosyalari kontrol ediliyor...${NC}"
HTACCESS_FILES=$(find /var/www -name ".htaccess" -type f 2>/dev/null)
for htaccess in $HTACCESS_FILES; do
    if grep -qi "AuthType\|AuthUserFile\|Require valid-user" "$htaccess"; then
        echo -e "${YELLOW}Auth ayari bulundu: $htaccess${NC}"
        echo "Yedek olusturuluyor..."
        sudo cp "$htaccess" "${htaccess}.backup.$(date +%Y%m%d)"

        # Auth satirlarini yorum yap
        sudo sed -i 's/^\([[:space:]]*\)AuthType/\1# AuthType/' "$htaccess"
        sudo sed -i 's/^\([[:space:]]*\)AuthUserFile/\1# AuthUserFile/' "$htaccess"
        sudo sed -i 's/^\([[:space:]]*\)AuthName/\1# AuthName/' "$htaccess"
        sudo sed -i 's/^\([[:space:]]*\)Require valid-user/\1# Require valid-user/' "$htaccess"
        echo -e "${GREEN}Auth devre disi birakildi: $htaccess${NC}"
    fi
done

# 5. Nginx yapilandirmasini test et
echo ""
echo -e "${YELLOW}[5/6] Nginx yapilandirmasi test ediliyor...${NC}"
if sudo nginx -t 2>&1; then
    echo -e "${GREEN}Nginx yapilandirmasi gecerli${NC}"
else
    echo -e "${RED}Nginx yapilandirmasinda hata var!${NC}"
    echo "Lutfen /etc/nginx/ altindaki dosyalari kontrol edin"
fi

# 6. Servisleri yeniden baslat
echo ""
echo -e "${YELLOW}[6/6] Servisler yeniden baslatiliyor...${NC}"
sudo systemctl reload nginx
echo -e "${GREEN}Nginx yeniden yuklendi${NC}"

# PHP-FPM'i de yeniden baslat
for ver in 8.2 8.1 8.0 7.4; do
    if systemctl is-active --quiet php${ver}-fpm 2>/dev/null; then
        sudo systemctl restart php${ver}-fpm
        echo -e "${GREEN}PHP ${ver}-FPM yeniden baslatildi${NC}"
        break
    fi
done

echo ""
echo "=== ISLEM TAMAMLANDI ==="
echo ""
echo "Simdi sesklon.com adresini tekrar ziyaret edin."
echo "Sorunlar devam ederse asagidaki komutlari calistirin:"
echo ""
echo "  sudo tail -f /var/log/nginx/error.log"
echo "  sudo tail -f /var/log/php*-fpm.log"
echo ""
