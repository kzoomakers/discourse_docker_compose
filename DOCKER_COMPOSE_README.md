# Discourse Docker Compose Setup

This docker-compose configuration provides a fully functional Discourse forum that can be started with a single command.

## Quick Start

### Prerequisites

- Docker Engine 20.10.0 or higher
- Docker Compose v2.0 or higher
- At least 2GB of RAM available
- At least 10GB of free disk space

### Basic Setup

1. **Copy the environment file:**
   ```bash
   cp .env.example .env
   ```

2. **Edit the `.env` file with your configuration:**
   ```bash
   nano .env
   ```
   
   **Required changes:**
   - `DISCOURSE_HOSTNAME`: Your domain name (e.g., `forum.example.com` or `localhost` for testing)
   - `DISCOURSE_DEVELOPER_EMAILS`: Your admin email address
   - `DISCOURSE_HTTP_PORT`: HTTP port (default: 8080, change if needed)
   - `DISCOURSE_HTTPS_PORT`: HTTPS port (default: 8443, change if needed)
   - SMTP settings (required for email functionality)

3. **Start Discourse:**
   ```bash
   docker compose up -d
   ```

4. **Monitor the initial setup (first run takes 10-15 minutes):**
   ```bash
   docker compose logs -f discourse
   ```

5. **Access your forum:**
   - Open your browser to `http://localhost:8080` (or your configured port)
   - Complete the initial setup wizard
   - Create your admin account

## Configuration

### Environment Variables

All configuration is done through the `.env` file:

#### Required Settings

- **DISCOURSE_HOSTNAME**: The domain name for your forum
  - For local testing: `localhost`
  - For production: `forum.yourdomain.com`

- **DISCOURSE_DEVELOPER_EMAILS**: Comma-separated list of admin emails
  - Example: `admin@example.com,moderator@example.com`

#### Port Configuration

- **DISCOURSE_HTTP_PORT**: HTTP port (default: 8080)
  - Change this if port 8080 is already in use
  - Set to 80 for standard HTTP (if available)
  
- **DISCOURSE_HTTPS_PORT**: HTTPS port (default: 8443)
  - Change this if port 8443 is already in use
  - Set to 443 for standard HTTPS (if available)

**Example configurations:**
```bash
# Default (non-standard ports to avoid conflicts)
DISCOURSE_HTTP_PORT=8080
DISCOURSE_HTTPS_PORT=8443
# Access at: http://localhost:8080

# Custom ports
DISCOURSE_HTTP_PORT=9090
DISCOURSE_HTTPS_PORT=9443
# Access at: http://localhost:9090

# Standard ports (if available)
DISCOURSE_HTTP_PORT=80
DISCOURSE_HTTPS_PORT=443
# Access at: http://localhost
```

#### SMTP Configuration (Required for Email)

Discourse requires email to function properly. Configure these with your SMTP provider:

- **DISCOURSE_SMTP_ADDRESS**: SMTP server address
- **DISCOURSE_SMTP_PORT**: SMTP port (usually 587 for TLS, 465 for SSL)
- **DISCOURSE_SMTP_USER_NAME**: SMTP username
- **DISCOURSE_SMTP_PASSWORD**: SMTP password
- **DISCOURSE_SMTP_ENABLE_START_TLS**: Enable TLS (true/false)

**Popular SMTP Providers:**
- **Gmail**: smtp.gmail.com (port 587)
- **SendGrid**: smtp.sendgrid.net (port 587)
- **Mailgun**: smtp.mailgun.org (port 587)
- **Amazon SES**: email-smtp.region.amazonaws.com (port 587)

#### Performance Settings

- **UNICORN_WORKERS**: Number of web workers (default: 3)
  - Recommended: 1 worker per 1GB of RAM
  - Minimum: 2 workers
  - For 2GB RAM: 2 workers
  - For 4GB RAM: 3-4 workers

## Docker Compose Commands

### Start Discourse
```bash
docker compose up -d
```

### Stop Discourse
```bash
docker compose down
```

### View Logs
```bash
# All services
docker compose logs -f

# Discourse only
docker compose logs -f discourse

# PostgreSQL only
docker compose logs -f postgres

# Redis only
docker compose logs -f redis
```

### Restart Services
```bash
# Restart all
docker compose restart

# Restart specific service
docker compose restart discourse
```

### Access Discourse Console
```bash
docker compose exec discourse bash
cd /var/www/discourse
su discourse -c 'RAILS_ENV=production bundle exec rails console'
```

### Backup Database
```bash
docker compose exec postgres pg_dump -U discourse discourse > backup.sql
```

### Restore Database
```bash
cat backup.sql | docker compose exec -T postgres psql -U discourse discourse
```

## Data Persistence

All data is stored in Docker volumes:

- **postgres_data**: PostgreSQL database
- **redis_data**: Redis cache and sessions
- **discourse_shared**: Uploads, backups, and logs
- **discourse_logs**: Application logs

### Backup Volumes
```bash
# Create backup directory
mkdir -p backups

# Backup PostgreSQL
docker compose exec postgres pg_dump -U discourse discourse | gzip > backups/discourse_db_$(date +%Y%m%d_%H%M%S).sql.gz

# Backup uploads and shared data
docker run --rm -v discourse_docker_discourse_shared:/data -v $(pwd)/backups:/backup alpine tar czf /backup/discourse_shared_$(date +%Y%m%d_%H%M%S).tar.gz -C /data .
```

## Troubleshooting

### First Run Takes Long Time
The first startup takes 10-15 minutes because it:
- Clones the Discourse repository
- Installs Ruby and Node dependencies
- Creates and migrates the database
- Precompiles assets

This is normal. Subsequent starts are much faster (< 1 minute).

### Cannot Access Forum
1. Check if all services are running:
   ```bash
   docker compose ps
   ```

2. Check logs for errors:
   ```bash
   docker compose logs discourse
   ```

3. Verify hostname configuration in `.env`

### Email Not Working
1. Verify SMTP settings in `.env`
2. Test SMTP connection:
   ```bash
   docker compose exec discourse bash
   cd /var/www/discourse
   su discourse -c 'RAILS_ENV=production bundle exec rails console'
   # In Rails console:
   # Email.test_email('your@email.com').deliver_now
   ```

### Database Connection Issues
1. Check PostgreSQL is running:
   ```bash
   docker compose ps postgres
   ```

2. Check PostgreSQL logs:
   ```bash
   docker compose logs postgres
   ```

3. Verify database credentials in `.env`

### Out of Memory
If you see memory errors:
1. Reduce `UNICORN_WORKERS` in `.env`
2. Increase Docker memory limit
3. Add swap space to your system

### Reset Everything
**WARNING: This deletes all data!**
```bash
docker compose down -v
docker compose up -d
```

## Updating Discourse

To update to the latest stable version:

```bash
# Stop services
docker compose down

# Pull latest images
docker compose pull

# Start services
docker compose up -d

# Monitor update process
docker compose logs -f discourse
```

## Production Deployment

For production use:

1. **Use a proper domain name** in `DISCOURSE_HOSTNAME`
2. **Configure SSL/TLS** (use a reverse proxy like Nginx or Traefik)
3. **Set up proper SMTP** with a reliable email service
4. **Configure backups** (automated database and file backups)
5. **Monitor resources** (CPU, RAM, disk space)
6. **Set up monitoring** (logs, uptime, performance)

### Recommended: Use Nginx Reverse Proxy with SSL

Create an `nginx.conf` for SSL termination:
```nginx
server {
    listen 80;
    server_name forum.example.com;
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name forum.example.com;

    ssl_certificate /etc/ssl/certs/forum.example.com.crt;
    ssl_certificate_key /etc/ssl/private/forum.example.com.key;

    location / {
        proxy_pass http://localhost:80;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

## Architecture

This setup includes:

- **PostgreSQL 15**: Database server
- **Redis 7**: Cache and session store
- **Discourse**: Ruby on Rails application with Nginx

All services run in separate containers and communicate over a private network.

## Support

For issues specific to this Docker Compose setup, check the logs and troubleshooting section above.

For Discourse-specific issues, visit:
- [Discourse Meta](https://meta.discourse.org/)
- [Discourse GitHub](https://github.com/discourse/discourse)

## License

This docker-compose configuration is provided as-is. Discourse itself is licensed under GPL v2.