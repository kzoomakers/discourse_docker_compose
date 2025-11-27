# Quick Start Guide

## Restart with Fixed Configuration

The initialization script has been updated to fix the slow startup issue. Follow these steps:

```bash
# 1. Stop and remove the current containers
docker compose down

# 2. Start fresh
docker compose up -d

# 3. Monitor the startup (first time takes 10-15 minutes)
docker compose logs -f discourse

# 4. Once you see "Starting Discourse application..." and "Puma starting", 
#    wait about 30 seconds then access http://localhost
```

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
Puma starting in single mode...
* Listening on http://0.0.0.0:3000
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
2. **Port 80 already in use** - Stop other services using port 80
3. **Out of memory** - Reduce UNICORN_WORKERS in .env file

## After Successful Startup

1. Open http://localhost in your browser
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
- SMTP settings (for email functionality)

## Need Help?

Check the full documentation in `DOCKER_COMPOSE_README.md`