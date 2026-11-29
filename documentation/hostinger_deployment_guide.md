# Hostinger Production Deployment & Operations Guide
**Bisma Tailors &bull; Complete Management System, REST API & Public Website**

---

## 1. Architectural Overview & Hosting Strategy

The Bisma Tailors platform operates as a **single unified Laravel application** sharing one central MySQL database across three distinct domains:

| Subdomain | Public Access | Purpose | Target Document Root |
| :--- | :---: | :--- | :--- |
| **`tailors.bismamall.com`** | Public | Customer acquisition, craft trust, fabric catalogue, consultation booking, live slip tracker. | `.../tailors_backend/public` |
| **`workroom.tailors.bismamall.com`** | Private (Staff) | Protected operations: floor order intake, measurement snapshots, append-only payment ledger, 80mm thermal slip printing, and audit log. | `.../tailors_backend/public` |
| **`api.tailors.bismamall.com`** | Private (API) | High-performance REST API consumed by mobile Flutter app and web clients with Sanctum tokens. | `.../tailors_backend/public` |

All three domains resolve to the **same directory** (`tailors_backend/public`), allowing Laravel's built-in `Route::domain()` routing to serve the appropriate portal seamlessly without duplicating code or databases.

---

## 2. Pre-Deployment Checklist on Hostinger hPanel

Before uploading the release bundle, ensure the following in Hostinger hPanel:

1. **PHP Version**:
   - Go to **Advanced &rarr; PHP Configuration**.
   - Select **PHP 8.2** or **PHP 8.3**.
   - Verify required extensions are enabled: `pdo_mysql`, `mbstring`, `openssl`, `bcmath`, `curl`, `json`, `gd`, `zip`, `tokenizer`.
2. **SSL Certificates (HTTPS)**:
   - Go to **Security &rarr; SSL**.
   - Issue free Let's Encrypt SSL certificates for:
     - `tailors.bismamall.com`
     - `workroom.tailors.bismamall.com`
     - `api.tailors.bismamall.com`
   - Enable **Force HTTPS** for all three.
3. **MySQL Database**:
   - Go to **Databases &rarr; Management**.
   - Create a new MySQL database: `u123456789_bisma_tailors`.
   - Create a database user with full privileges: `u123456789_tailor_user`.
   - Note the database name, username, and password.

---

## 3. Subdomain Document Root Setup

In Hostinger hPanel &rarr; **Domains &rarr; Subdomains**:

1. Create Subdomain: **`tailors`**
   - Custom folder: `tailors_backend/public`
2. Create Subdomain: **`workroom.tailors`**
   - Custom folder: `tailors_backend/public`
3. Create Subdomain: **`api.tailors`**
   - Custom folder: `tailors_backend/public`

> [!IMPORTANT]
> By pointing all three subdomains to `tailors_backend/public`, the application core (`app`, `config`, `storage`, `routes`, `.env`) resides safely one level above the public web root (`tailors_backend/`), preventing unauthorized direct web access to `.env` or application source files.

---

## 4. Deploying the Application Archive

The deployment package has been built and verified at:
`backend/dist/bisma_tailors_hostinger_release.zip` (16.74 MB).

### Step 4.1: Upload and Extract
1. Open **Files &rarr; File Manager** in Hostinger hPanel.
2. In your home directory (e.g. `/home/u123456789/` or adjacent to `public_html/`), create folder `tailors_backend`.
3. Upload `bisma_tailors_hostinger_release.zip` into `tailors_backend`.
4. Right-click and choose **Extract**.

### Step 4.2: Configure `.env`
1. Inside `tailors_backend/`, copy `.env.production.example` to `.env`.
2. Edit `.env` and fill in your actual production values:
   ```env
   APP_NAME="Bisma Tailors"
   APP_ENV=production
   APP_KEY=base64:... (Generated via step below)
   APP_DEBUG=false
   APP_URL=https://tailors.bismamall.com

   DOMAIN_PUBLIC=tailors.bismamall.com
   DOMAIN_WORKROOM=workroom.tailors.bismamall.com
   DOMAIN_API=api.tailors.bismamall.com

   DB_CONNECTION=mysql
   DB_HOST=127.0.0.1
   DB_PORT=3306
   DB_DATABASE=u123456789_bisma_tailors
   DB_USERNAME=u123456789_tailor_user
   DB_PASSWORD=YOUR_HOSTINGER_DB_PASSWORD

   SESSION_DRIVER=database
   CACHE_STORE=database
   FILESYSTEM_DISK=public
   ```

### Step 4.3: Run Database Migrations & Initial Seeders
Open **SSH Console** or Hostinger Terminal:
```bash
cd /home/u123456789/tailors_backend

# 1. Generate Application Key (if not already set)
php artisan key:generate --force

# 2. Run Database Migrations & Seed Default Roles/Users
php artisan migrate --force --seed

# 3. Create Storage Public Symlink
php artisan storage:link

# 4. Cache Configurations & Routes for High Performance
php artisan config:cache
php artisan route:cache
php artisan view:cache
```

### Step 4.4: Seeded Production Accounts
The migration seeder creates initial authorized staff accounts:
- **Shop Owner / Manager**:
  - Phone: `0308910018`
  - Password: `bisma123` *(Change immediately upon first login)*
  - Role: `owner` (Full portal access, financial ledgers, audit trail, device management)
- **Floor Tailor**:
  - Phone: `03089120018`
  - Password: `bisma123`
  - Role: `floor_tailor` (Mobile terminal intake, measurements, status updates)

---

## 5. Storage Permissions & Security Hardening

Ensure writable permissions on storage and cache directories:
```bash
chmod -R 775 storage bootstrap/cache
```

### `.htaccess` Verification
Ensure `tailors_backend/public/.htaccess` includes the Authorization header pass-through required for Sanctum Bearer tokens:
```apache
<IfModule mod_rewrite.c>
    RewriteEngine On
    RewriteCond %{HTTP:Authorization} .
    RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]
</IfModule>
```

---

## 6. Hostinger Scheduled Automation (Cron Job)

To enable automatic overdue order detection, daily delivery awareness alerts, and draft cleanup:
1. Go to Hostinger hPanel &rarr; **Advanced &rarr; Cron Jobs**.
2. Set Type: **Custom**.
3. Command:
   ```bash
   /usr/bin/php /home/u123456789/tailors_backend/artisan schedule:run >> /dev/null 2>&1
   ```
4. Schedule: **Once per minute (`* * * * *`)**.

---

## 7. Connecting the Mobile Flutter App

1. The compiled ARM64 release APK is located at:
   `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (18.4 MB).
2. Install this APK on staff Android devices.
3. In `lib/core/api/api_client.dart`, ensure `baseUrl` is set to:
   ```dart
   https://api.tailors.bismamall.com/api/v1
   ```
4. Staff can sign in using their phone and password (`0308910018` / `03089120018`).
5. When offline, tailors can tap **Continue in Offline Mode** to book orders locally in SQLite; when network connectivity resumes, the top sync banner synchronizes all drafts automatically to the central database in one tap.

---

## 8. Operational Verification Checklist

- [ ] **Public Website**: Visit `https://tailors.bismamall.com`. Verify hero, services, fabric guide, and consultation form.
- [ ] **Public Order Tracker**: Enter an active slip number (`BT-2026-00001`) at `https://tailors.bismamall.com/track` and verify the live 5-stage progress stepper.
- [ ] **Workroom Portal**: Visit `https://workroom.tailors.bismamall.com`. Confirm unauthenticated redirect to `/login`, verify `<meta name="robots" content="noindex, nofollow">`, and sign in as owner.
- [ ] **Thermal Print Slip**: In Workroom, open an order and click **Print Slip** to verify 80mm ESC/POS layout formatting.
- [ ] **Web Enquiries**: In Workroom, verify the **Web Enquiries** tab displays consultation requests submitted on the public website.
- [ ] **API Health Check**: Visit `https://api.tailors.bismamall.com/api/v1/health` and verify `{"status":"ok","database":"connected"}`.

