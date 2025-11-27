# Quick Start Guide

## Restart with Fixed Configuration

The initialization script has been updated to fix the slow startup issue. Follow these steps:

```bash
# 1. Copy and configure environment
cp .env.example .env
nano .env  # Edit configuration (see below)

# 2. Start Discourse
docker compose up -d

# 3. Monitor the startup (first time takes 10-15 minutes)
docker compose logs -f discourse

# 4. Once you see "Starting Discourse application..." and "Puma starting", 
#    wait about 30 seconds then access http://localhost:8080
```

## Port Configuration

By default, Discourse runs on ports **8080** (HTTP) and **8443** (HTTPS) to avoid conflicts with other services.

To change the ports, edit your `.env` file:
```bash
# Use different ports if needed
DISCOURSE_HTTP_PORT=9090
DISCOURSE_HTTPS_PORT=9443
```

Then access Discourse at: `http://localhost:9090`

### Using Standard Ports (80/443)

If you want to use standard ports and they're available:
```bash
DISCOURSE_HTTP_PORT=80
DISCOURSE_HTTPS_PORT=443
```

Then access at: `http://localhost`

## What to Expect

### First Startup Timeline:
- **0-1 min**: Cloning Discourse repository
- **1-5 min**: Installing Ruby gems and Node packages
- **5-7 min**: Database setup and migrations
- **7-15 min**: Asset precompilation
- **15+ min**: Discourse ready!

### Successful Startup Indicators:
Look for these messages in the logs:
```
Starting Nginx...
Starting Discourse application...
Puma starting in cluster mode...
* Listening on unix:///home/discourse/discourse/tmp/sockets/puma.sock
```

## Troubleshooting

### If startup seems stuck:
```bash
# Check what's running inside the container
docker exec discourse_app ps aux

# Check detailed logs
docker logs discourse_app --tail 200
```

### If you need to start over:
```bash
# Remove everything and start fresh
docker compose down -v
docker compose up -d
```

### Common Issues:

1. **"Empty reply from server"** - Container is still initializing, wait longer
2. **Port already in use** - Change `DISCOURSE_HTTP_PORT` in `.env` file
3. **Out of memory** - Reduce UNICORN_WORKERS in .env file

## After Successful Startup

1. Open http://localhost:8080 (or your configured port) in your browser
2. Complete the setup wizard
3. Create your admin account
4. Configure your forum settings

## Configuration

Create a `.env` file from the example:
```bash
cp .env.example .env
nano .env
```

Minimum required changes:
- `DISCOURSE_HOSTNAME` - Your domain or `localhost`
- `DISCOURSE_DEVELOPER_EMAILS` - Your email
- `DISCOURSE_HTTP_PORT` - HTTP port (default: 8080)
- `DISCOURSE_HTTPS_PORT` - HTTPS port (default: 8443)
- SMTP settings (for email functionality)

## Need Help?

Check the full documentation in `DOCKER_COMPOSE_README.md`