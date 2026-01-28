# Sesklon.com - 502 Hatasi ve Login Prompt Duzeltme

Bu repo, sesklon.com sitesindeki iki sorunu cozmek icin gerekli dosyalari icerir:

1. **502 Bad Gateway Hatasi** - Sunucu backend'e ulasamiyor
2. **Login Prompt Sorunu** - Site acildiginda kullanici adi/parola soruyor

## Hizli Cozum

Sunucunuza SSH ile baglanin ve asagidaki komutu calistirin:

```bash
# Scripti sunucuya kopyalayin ve calistirin
sudo bash fix-502-error.sh
```

## Manuel Cozum

### 502 Hatasini Duzeltme

502 hatasi genellikle su nedenlerden kaynaklanir:

1. **PHP-FPM calisimiyor**
   ```bash
   # PHP-FPM durumunu kontrol et
   sudo systemctl status php8.1-fpm

   # Calismiyorsa baslat
   sudo systemctl start php8.1-fpm
   sudo systemctl enable php8.1-fpm
   ```

2. **Nginx dogru yapilandirilmamis**
   ```bash
   # Nginx yapilandirmasini test et
   sudo nginx -t

   # Hata yoksa yeniden yukle
   sudo systemctl reload nginx
   ```

3. **Socket dosyasi yanlis**
   `/etc/nginx/sites-enabled/` altindaki config dosyasinda PHP socket yolunu kontrol edin:
   ```nginx
   fastcgi_pass unix:/var/run/php/php8.1-fpm.sock;
   ```

### Login Prompt'u Kaldirma

Site acildiginda kullanici adi/parola sormamasini istiyorsaniz:

1. **Nginx config'de auth_basic'i kaldir**
   ```bash
   sudo nano /etc/nginx/sites-enabled/sesklon.conf
   ```

   Bu satirlari bulun ve basa # ekleyin:
   ```nginx
   # auth_basic "Restricted";
   # auth_basic_user_file /etc/nginx/.htpasswd;
   ```

2. **.htaccess dosyasini kontrol et** (varsa)
   ```bash
   sudo nano /var/www/sesklon.com/.htaccess
   ```

   Bu satirlari yorum satirina cevirin:
   ```apache
   # AuthType Basic
   # AuthName "Restricted"
   # AuthUserFile /path/to/.htpasswd
   # Require valid-user
   ```

3. **Nginx'i yeniden yukle**
   ```bash
   sudo nginx -t && sudo systemctl reload nginx
   ```

## Dosya Yapisi

```
.
├── nginx/
│   └── sesklon.conf      # Ornek Nginx yapilandirmasi
├── errors/
│   └── 502.html          # Ozel 502 hata sayfasi
├── fix-502-error.sh      # Otomatik duzeltme scripti
└── README.md             # Bu dosya
```

## Nginx Yapilandirmasini Kullanma

```bash
# Mevcut nginx config'inizi yedekleyin
sudo cp /etc/nginx/sites-enabled/sesklon.conf /etc/nginx/sites-enabled/sesklon.conf.backup

# Yeni config'i kopyalayin
sudo cp nginx/sesklon.conf /etc/nginx/sites-enabled/sesklon.conf

# Kendi ayarlariniza gore duzenleyin
sudo nano /etc/nginx/sites-enabled/sesklon.conf

# Test edin ve yeniden yukleyin
sudo nginx -t && sudo systemctl reload nginx
```

## Hata Ayiklama

Sorun devam ederse log dosyalarini kontrol edin:

```bash
# Nginx hata loglari
sudo tail -f /var/log/nginx/error.log

# PHP-FPM loglari
sudo tail -f /var/log/php8.1-fpm.log

# Sistem loglari
sudo journalctl -u nginx -f
sudo journalctl -u php8.1-fpm -f
```

## Destek

Sorunlar icin: info@sesklon.com
