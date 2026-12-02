# Inception

## About the project

Inception is a system administration project focused on building a small infrastructure using Docker and Docker Compose.

The infrastructure consists of three independent services running in their own custom Docker images:

- **NGINX** — web server and HTTPS entry point.
- **WordPress** — website and PHP-FPM application.
- **MariaDB** — relational database used by WordPress.

All services are connected through a dedicated Docker bridge network.

## Architecture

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

## Services

| Service | Base image | Internal port | Purpose |
|---|---|---:|---|
| NGINX | Debian 12 | 443 | HTTPS web server |
| WordPress | Debian 12 | 9000 | PHP-FPM application |
| MariaDB | Debian 12 | 3306 | Database server |

Only port **443** is published on the host. Ports 9000 and 3306 are accessible through the internal Docker network.

NGINX supports TLS 1.2 and TLS 1.3.

## Data persistence

The project uses Docker named volumes backed by host directories.

| Volume | Container path | Host path |
|---|---|---|
| mariadb_data | `/var/lib/mysql` | `${DATA_PATH}/mariadb` |
| wordpress_data | `/var/www/html` | `${DATA_PATH}/wordpress` |

This allows data to survive container removal and recreation.

## Requirements

- Linux virtual machine
- Docker Engine
- Docker Compose plugin
- GNU Make
- Git

## Configuration

Before starting the infrastructure:

1. Create `srcs/.env` with the required environment variables.
2. Create the required secret files inside the root `secrets/` directory.
3. Set appropriate permissions on secret files.
4. Create the host data directories specified by `DATA_PATH`.

The environment file must contain the configuration variables used by Docker Compose, including:

- `DOMAIN_NAME`
- `DATA_PATH`
- `MYSQL_DATABASE`
- `MYSQL_USER`
- `WORDPRESS_TITLE`
- `WORDPRESS_ADMIN_USER`
- `WORDPRESS_ADMIN_EMAIL`
- `WORDPRESS_USER`
- `WORDPRESS_USER_EMAIL`

Passwords are stored separately using Docker secrets. Do not commit `.env` or secret files to Git.

## Build and run

Build and start all services:

```bash
make
```

Build images:

```bash
make build
```

Start services:

```bash
make up
```

Check running containers:

```bash
make ps
```

View service logs:

```bash
make logs
```

Stop services:

```bash
make down
```

## Access the website

Configure the domain name to resolve to the virtual machine's IP address.

For a local test environment, add the following entry to `/etc/hosts`:

```text
127.0.0.1 ahapetro.42.fr
```

Open:

```text
https://ahapetro.42.fr
```

The project uses a self-signed TLS certificate, so the browser may display a certificate warning during local testing.

## Cleanup

```bash
make clean
make fclean
```

These targets remove containers and, for `fclean`, project images. They do not delete the persistent host data directories.

**Warning:** Removing the contents of the host data directories will permanently delete the stored WordPress and MariaDB data.

## Project structure

```text
Inception/
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        ├── nginx/
        └── wordpress/
```
