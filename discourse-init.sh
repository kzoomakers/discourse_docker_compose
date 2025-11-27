#!/bin/bash
set -e

echo "Starting Discourse initialization..."

# Wait for services
echo "Waiting for PostgreSQL and Redis..."
sleep 10

# Check if Discourse is already installed
if [ ! -d /var/www/discourse ]; then
    echo "Cloning Discourse repository..."
    git clone --depth 1 --branch stable https://github.com/discourse/discourse.git /var/www/discourse
fi

cd /var/www/discourse

# Create discourse user if it doesn't exist
if ! id -u discourse &>/dev/null; then
    echo "Creating discourse user..."
    useradd -m -s /bin/bash discourse
    usermod -aG www-data discourse
fi

# Create symlink for Puma (it expects /home/discourse/discourse)
echo "Creating directory symlinks..."
mkdir -p /home/discourse
if [ ! -L /home/discourse/discourse ]; then
    ln -sf /var/www/discourse /home/discourse/discourse
fi

# Setup directories
echo "Setting up directories..."
mkdir -p /shared/log/rails /shared/uploads /shared/backups /shared/tmp/backups /shared/tmp/restores
mkdir -p tmp/pids tmp/sockets log public/uploads public/backups
mkdir -p /var/log/nginx /var/nginx/cache

# Create database configuration
echo "Creating database configuration..."
cat > config/database.yml << 'DBEOF'
production:
  adapter: postgresql
  database: discourse
  username: discourse
  password: discourse_password
  host: postgres
  port: 5432
  pool: 25
  timeout: 5000
  prepared_statements: false
DBEOF

# Create discourse configuration
echo "Creating discourse configuration..."
cat > config/discourse.conf << 'CONFEOF'
db_host = postgres
db_port = 5432
db_name = discourse
db_username = discourse
db_password = discourse_password
redis_host = redis
redis_port = 6379
CONFEOF

# Set permissions only on critical files/directories (much faster than recursive chown)
echo "Setting permissions..."
chown discourse:www-data config/database.yml config/discourse.conf
chmod 600 config/database.yml config/discourse.conf
chown -R discourse:www-data tmp log public/uploads public/backups /shared
chown -R discourse:www-data /home/discourse

# Check if we need to install dependencies
if [ ! -d vendor/bundle ] || [ ! -d node_modules ]; then
    echo "Installing dependencies..."
    
    # Change to discourse user for installations
    chown discourse:www-data /var/www/discourse
    
    # Install Ruby dependencies
    echo "Installing Ruby gems (this may take a few minutes)..."
    su discourse -c 'bundle config set --local deployment true'
    su discourse -c 'bundle config set --local without test:development'
    su discourse -c 'bundle install --jobs 4'
    
    # Install Node dependencies
    echo "Installing Node packages..."
    if [ -f yarn.lock ]; then
        su discourse -c 'yarn install --frozen-lockfile --production'
    elif [ -f pnpm-lock.yaml ]; then
        su discourse -c 'pnpm install --frozen-lockfile --prod'
    fi
fi

# Enable PostgreSQL extensions before database setup
echo "Enabling PostgreSQL extensions..."
PGPASSWORD=discourse_password psql -h postgres -U discourse -d discourse -c "CREATE EXTENSION IF NOT EXISTS hstore;" || true
PGPASSWORD=discourse_password psql -h postgres -U discourse -d discourse -c "CREATE EXTENSION IF NOT EXISTS pg_trgm;" || true
PGPASSWORD=discourse_password psql -h postgres -U discourse -d discourse -c "CREATE EXTENSION IF NOT EXISTS vector;" || true

# Setup database
echo "Setting up database..."
su discourse -c 'RAILS_ENV=production bundle exec rake db:create' || true
su discourse -c 'RAILS_ENV=production bundle exec rake db:migrate'

# Precompile assets if needed
if [ ! -d public/assets ]; then
    echo "Precompiling assets (this may take 10-15 minutes)..."
    su discourse -c 'RAILS_ENV=production bundle exec rake assets:precompile'
fi

# Configure Nginx
echo "Configuring Nginx..."
if [ -f config/nginx.sample.conf ]; then
    cp config/nginx.sample.conf /etc/nginx/conf.d/discourse.conf
    rm -f /etc/nginx/sites-enabled/default
    
    # Update Nginx config to use Unix socket instead of TCP
    sed -i 's|server 127.0.0.1:3000;|server unix:/home/discourse/discourse/tmp/sockets/puma.sock;|' /etc/nginx/conf.d/discourse.conf
    sed -i 's/listen 80;/listen 80 default_server;/' /etc/nginx/conf.d/discourse.conf
    sed -i 's/server_name.*/server_name _;/' /etc/nginx/conf.d/discourse.conf
fi

# Start Nginx
echo "Starting Nginx..."
nginx

# Start Discourse
echo "Starting Discourse application..."
cd /var/www/discourse
exec su discourse -c 'cd /var/www/discourse && RAILS_ENV=production bundle exec puma -C config/puma.rb'