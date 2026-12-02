# Developer Documentation

## 1. Project Overview

Inception is a system administration project that builds a small infrastructure using Docker and Docker Compose.

The infrastructure consists of three independent services:

- **NGINX** — handles HTTPS connections and forwards PHP requests to PHP-FPM.
- **WordPress** — provides the website and executes PHP code through PHP-FPM.
- **MariaDB** — stores WordPress database information.

Each service is built from its own custom Dockerfile using Debian 12.15 slim as the base image.

The services communicate through a dedicated Docker bridge network.

## 2. Project Structure

```text
Inception/
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
│   ├── db_password.txt
│   ├── db_root_password.txt
│   ├── wp_admin_password.txt
│   └── wp_user_password.txt
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/
        │   │   └── 99-inception.cnf
        │   └── tools/
        │       └── init.sh
        ├── nginx/
        │   ├── Dockerfile
        │   ├── conf/
        │   │   └── default.conf.template
        │   └── tools/
        │       └── entrypoint.sh
        └── wordpress/
            ├── Dockerfile
            ├── conf/
            │   └── www.conf
            └── tools/
                ├── entrypoint.sh
                └── manage-users.php
```

## 3. System Architecture

The infrastructure contains three services connected through the `inception` Docker bridge network.

```text
                    Web Browser
                         |
                    HTTPS :443
                         |
                         v
                    +---------+
                    |  NGINX  |
                    +---------+
                         |
                   FastCGI :9000
                         |
                         v
                   +-----------+
                   | WordPress |
                   |  PHP-FPM  |
                   +-----------+
                         |
                   MySQL :3306
                         |
                         v
                    +---------+
                    | MariaDB |
                    +---------+
```

### Request Processing

1. The browser establishes an HTTPS connection to NGINX on port 443.
2. NGINX serves static files directly when possible.
3. PHP requests are forwarded to WordPress PHP-FPM through FastCGI on port 9000.
4. PHP-FPM executes the WordPress PHP code.
5. WordPress communicates with MariaDB through the MySQL protocol on port 3306.
6. The application response returns through NGINX to the browser over HTTPS.

NGINX does not execute PHP code. PHP-FPM is responsible for executing PHP scripts.

## 4. Docker Compose Configuration

The main infrastructure configuration is located in:

`srcs/docker-compose.yml`

### Services

The Compose file defines three services.

| Service | Image | Build context | Purpose |
|---|---|---|---|
| mariadb | `mariadb:inception` | `./requirements/mariadb` | Database |
| wordpress | `wordpress:inception` | `./requirements/wordpress` | PHP application |
| nginx | `nginx:inception` | `./requirements/nginx` | HTTPS web server |

Each image is built from its own Dockerfile.

All three services use:

```yaml
restart: always
```

This configures Docker to restart the containers automatically according to the `always` restart policy.

### Service Dependencies

```yaml
wordpress:
  depends_on:
    - mariadb

nginx:
  depends_on:
    - wordpress
```

This defines the service startup order:

1. MariaDB
2. WordPress
3. NGINX

The short `depends_on` syntax controls startup order, but does not guarantee that a dependency is ready to accept connections.

The WordPress entrypoint therefore implements an additional readiness check before continuing its initialization.

### Published Ports

Only NGINX publishes a port:

```yaml
ports:
  - "443:443"
```

The host's port 443 is mapped to port 443 inside the NGINX container.

MariaDB port 3306 and PHP-FPM port 9000 are not published on the host. They are used for internal communication through the Docker network.

The `EXPOSE` instructions in Dockerfiles document the intended container ports; they do not publish those ports on the host.

## 5. Docker Network

The project defines a dedicated bridge network:

```yaml
networks:
  inception:
    driver: bridge
```

All three services are connected to this network.

Docker provides internal DNS resolution using Compose service names.

Examples:

```text
NGINX      -> wordpress:9000
WordPress  -> mariadb:3306
```

Container IP addresses may change when containers are recreated. Service names remain the stable names used by the application.

### Internal Communication

- NGINX uses FastCGI to communicate with WordPress PHP-FPM.
- WordPress uses the MySQL protocol to communicate with MariaDB.

The database is not directly exposed through a published host port.

## 6. Persistent Volumes

The project defines two Docker named volumes.

### MariaDB Volume

```yaml
mariadb_data:
  driver: local
  driver_opts:
    type: none
    o: bind
    device: ${DATA_PATH}/mariadb
```

Container path:

```text
/var/lib/mysql
```

This volume stores MariaDB database files.

### WordPress Volume

```yaml
wordpress_data:
  driver: local
  driver_opts:
    type: none
    o: bind
    device: ${DATA_PATH}/wordpress
```

Container path:

```text
/var/www/html
```

This volume stores WordPress files, themes, plugins, uploads and configuration files.

### Shared WordPress Volume

Both WordPress and NGINX use the same volume.

WordPress:

```yaml
volumes:
  - wordpress_data:/var/www/html
```

NGINX:

```yaml
volumes:
  - wordpress_data:/var/www/html:ro
```

The `ro` option makes the volume read-only inside the NGINX container.

WordPress can modify website files, while NGINX can read and serve them.

The named volumes use the local Docker volume driver with bind mount options to connect the data to host directories configured through `DATA_PATH`.

Persistent data is not removed by ordinary container removal or recreation.

## 7. Docker Secrets and Environment Variables

### Environment Variables

The environment file is:

`srcs/.env`

It contains configuration values used by Docker Compose.

The variables include:

| Variable | Purpose |
|---|---|
| `DOMAIN_NAME` | Website domain |
| `DATA_PATH` | Host data directory |
| `MYSQL_DATABASE` | WordPress database name |
| `MYSQL_USER` | Database user |
| `WORDPRESS_TITLE` | Website title |
| `WORDPRESS_ADMIN_USER` | Administrator username |
| `WORDPRESS_ADMIN_EMAIL` | Administrator email |
| `WORDPRESS_USER` | Regular WordPress username |
| `WORDPRESS_USER_EMAIL` | Regular WordPress email |

### Docker Secrets

Passwords are stored separately in the root `secrets/` directory.

| Secret | Purpose |
|---|---|
| `db_password` | MariaDB application user password |
| `db_root_password` | MariaDB root password |
| `wp_admin_password` | WordPress administrator password |
| `wp_user_password` | WordPress regular user password |

Secrets are mounted inside the relevant containers under:

```text
/run/secrets/
```

The application scripts read the secret files when they need credentials.

Sensitive files must not be committed to Git.

## 8. Dockerfile Implementation

Each service has a separate Dockerfile.

All three use:

```dockerfile
FROM debian:12.15-slim
```

### MariaDB Dockerfile

Main responsibilities:

- Install MariaDB Server.
- Copy the MariaDB configuration file.
- Copy the initialization script.
- Set file permissions.
- Expose port 3306 inside the container.
- Use `init.sh` as the entrypoint.

Main installed package:

```text
mariadb-server
```

### WordPress Dockerfile

Main responsibilities:

- Install PHP 8.2 and PHP-FPM.
- Install required PHP extensions.
- Download and extract WordPress.
- Install WP-CLI.
- Copy PHP-FPM configuration.
- Copy WordPress startup and user-management scripts.
- Expose port 9000 inside the container.

Important packages include:

```text
php8.2-cli
php8.2-fpm
php8.2-mysql
php8.2-curl
php8.2-gd
php8.2-mbstring
php8.2-xml
php8.2-zip
```

### NGINX Dockerfile

Main responsibilities:

- Install NGINX.
- Install OpenSSL.
- Install gettext-base for `envsubst`.
- Remove the default NGINX configuration.
- Copy the configuration template.
- Copy the NGINX entrypoint.
- Expose port 443 inside the container.

## 9. Service Initialization

Each container has its own entrypoint script.

### MariaDB Initialization

File:

`srcs/requirements/mariadb/tools/init.sh`

The script performs the following operations:

1. Checks required environment variables.
2. Validates the database and username identifiers.
3. Checks that the required secret files exist and are not empty.
4. Creates the runtime and data directories.
5. Sets the MariaDB directory ownership.
6. Initializes the MariaDB system tables on first startup.
7. Checks whether the initialization marker exists.
8. Starts a temporary MariaDB process using a Unix socket and `--skip-networking`.
9. Waits until the temporary server becomes ready.
10. Creates the WordPress database and application user.
11. Sets passwords and grants database privileges.
12. Creates an initialization marker.
13. Shuts down the temporary server.
14. Starts the main MariaDB process using `exec`.

The initialization marker is stored inside the persistent database directory.

This prevents the initial database setup from being repeated every time the container starts.

The temporary server is started in the background so that the entrypoint can continue executing initialization commands.

The `$!` variable stores the PID of the most recently started background process. The script uses this PID to wait for or stop the temporary process.

The final command is:

```sh
exec mariadbd --user=mysql --console
```

This replaces the entrypoint shell with the main MariaDB process.

### WordPress Initialization

File:

`srcs/requirements/wordpress/tools/entrypoint.sh`

The script performs these operations:

1. Validates required environment variables.
2. Checks the required Docker secrets.
3. Waits until MariaDB accepts a real database connection.
4. Copies the WordPress source files into the persistent website directory when necessary.
5. Creates `wp-config.php` if it does not exist.
6. Installs WordPress if it has not already been installed.
7. Executes the user-management PHP script.
8. Sets WordPress file ownership.
9. Prepares the PHP-FPM runtime directory.
10. Starts PHP-FPM in the foreground.

The readiness check uses PHP's `mysqli` extension to connect to MariaDB and execute:

```sql
SELECT 1;
```

This verifies that the database accepts connections and can execute a query.

WordPress installation is performed using WP-CLI.

The database password is provided to WP-CLI through standard input when creating `wp-config.php`.

### WordPress User Management

File:

`srcs/requirements/wordpress/tools/manage-users.php`

This script ensures that two WordPress accounts exist:

- An administrator account with the `administrator` role.
- A regular account with the `subscriber` role.

If an account already exists, the script updates its configured properties. Otherwise, it creates the account.

Passwords are read from Docker secret files.

The script is executed through WP-CLI using `eval-file`.

### NGINX Initialization

File:

`srcs/requirements/nginx/tools/entrypoint.sh`

The script performs these operations:

1. Checks that `DOMAIN_NAME` is configured.
2. Creates the SSL directory.
3. Generates a self-signed TLS certificate if the certificate or private key is missing or empty.
4. Sets appropriate certificate and private-key permissions.
5. Generates the active NGINX configuration using `envsubst`.
6. Validates the configuration using `nginx -t`.
7. Starts NGINX in the foreground.

The generated certificate includes the configured domain in its Subject Alternative Name field.

The final command is:

```sh
exec nginx -g "daemon off;"
```

This keeps NGINX in the foreground as the container's main process.

## 10. NGINX Configuration

The NGINX configuration template is:

`srcs/requirements/nginx/conf/default.conf.template`

Important settings include:

```nginx
listen 443 ssl;
listen [::]:443 ssl;

server_name ${DOMAIN_NAME};

ssl_protocols TLSv1.2 TLSv1.3;

root /var/www/html;
index index.php index.html;

client_max_body_size 64M;
```

Only HTTPS is configured for the website.

### Request Handling

The main location uses:

```nginx
location / {
    try_files $uri $uri/ /index.php?$args;
}
```

This allows WordPress to handle URLs that do not correspond to existing static files or directories.

PHP requests are forwarded using:

```nginx
fastcgi_pass wordpress:9000;
```

The PHP script path is passed through:

```nginx
fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
```

Direct access to `wp-config.php` and hidden files is denied.

The `client_max_body_size` directive limits the maximum accepted request body size at the NGINX level.

## 11. PHP-FPM Configuration

The PHP-FPM pool configuration is:

`srcs/requirements/wordpress/conf/www.conf`

The pool is named:

```ini
[www]
```

Important settings:

```ini
user = www-data
group = www-data

listen = 9000

pm = dynamic
pm.max_children = 10
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
```

PHP-FPM listens on port 9000.

The dynamic process manager adjusts the number of PHP worker processes according to the workload.

The maximum number of worker processes is 10.

Worker processes run as `www-data`.

Additional output settings:

```ini
catch_workers_output = yes
decorate_workers_output = no
```

These settings control how worker standard output and standard error are collected and displayed.

## 12. Security Considerations

The project includes the following security-related configurations:

- Only NGINX publishes port 443.
- HTTP port 80 is not published.
- MariaDB and PHP-FPM ports are available through the internal Docker network.
- NGINX supports TLS 1.2 and TLS 1.3.
- Database and WordPress passwords are stored using Docker secrets.
- NGINX mounts the WordPress volume as read-only.
- Direct access to `wp-config.php` is denied.
- Hidden files are denied through NGINX configuration.
- The MariaDB initialization script validates database and username identifiers.

The TLS certificate is self-signed. Browsers may therefore display a certificate warning unless the certificate is explicitly trusted.

## 13. Makefile Commands

The project provides the following Makefile targets:

| Command | Purpose |
|---|---|
| `make` | Build and start the infrastructure |
| `make build` | Build Docker images |
| `make up` | Start services with build |
| `make down` | Remove containers and network |
| `make ps` | Display service status |
| `make logs` | Follow service logs |
| `make clean` | Remove containers and orphan containers |
| `make fclean` | Remove containers, orphan containers and project images |
| `make re` | Run `fclean` followed by `all` |

The cleanup commands do not remove the persistent host data directories or named volumes.

Removing persistent data requires a separate, intentional operation.

## 14. Useful Development and Debugging Commands

Validate the Compose configuration:

```bash
sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml config
```

Check running services:

```bash
make ps
```

View logs:

```bash
make logs
```

Test NGINX configuration:

```bash
sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml exec nginx nginx -t
```

Test PHP-FPM configuration:

```bash
sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml exec wordpress php-fpm8.2 -t
```

Inspect Docker network:

```bash
sudo docker network inspect srcs_inception
```

Inspect named volumes:

```bash
sudo docker volume inspect srcs_mariadb_data srcs_wordpress_data
```

Inspect container restart policies:

```bash
sudo docker inspect srcs-mariadb-1 srcs-wordpress-1 srcs-nginx-1 \
  --format '{{.Name}} -> {{.HostConfig.RestartPolicy.Name}}'
```

Check container PID 1 processes:

```bash
for container in srcs-mariadb-1 srcs-wordpress-1 srcs-nginx-1; do
    echo "=== $container ==="
    sudo docker exec "$container" sh -c \
        'tr "\000" " " < /proc/1/cmdline; echo'
done
```

## 15. Data Persistence and Recovery

MariaDB data is stored in the `mariadb_data` volume.

WordPress files are stored in the `wordpress_data` volume.

The volumes are backed by host directories configured through `DATA_PATH`.

Removing containers with:

```bash
make down
```

does not remove the persistent volumes or host data directories.

When the infrastructure is started again, newly created containers reconnect to the existing volumes.

Do not remove the host data directories unless intentionally performing a complete data reset.

## 16. Development Workflow

When modifying a service:

1. Update the corresponding Dockerfile, configuration or startup script.
2. Rebuild the affected image.
3. Recreate the affected service when necessary.
4. Inspect the service logs.
5. Validate the service configuration.
6. Test communication with dependent services.
7. Verify that persistent data remains available.

For example, to rebuild and recreate only MariaDB:

```bash
sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --build --no-deps mariadb
```

To rebuild and start the complete infrastructure:

```bash
sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --build
```
