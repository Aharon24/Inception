# User Documentation

## 1. Introduction

Inception provides a WordPress website accessible through a web browser using HTTPS.

The infrastructure consists of three services:

- **NGINX** handles secure HTTPS connections.
- **WordPress** provides the website and its content management system.
- **MariaDB** stores website data.

## 2. Requirements

To run this project, you need:

- A Linux environment.
- Docker Engine.
- Docker Compose plugin.
- GNU Make.
- A configured domain name.

## 3. Configuration

Before starting the infrastructure, prepare the environment configuration, Docker secrets and persistent data directories.

### Environment file

Create `srcs/.env` with the configuration variables required by Docker Compose:

- `DOMAIN_NAME`
- `DATA_PATH`
- `MYSQL_DATABASE`
- `MYSQL_USER`
- `WORDPRESS_TITLE`
- `WORDPRESS_ADMIN_USER`
- `WORDPRESS_ADMIN_EMAIL`
- `WORDPRESS_USER`
- `WORDPRESS_USER_EMAIL`

### Docker secrets

Create the following non-empty secret files inside the root `secrets/` directory:

- `db_password.txt`
- `db_root_password.txt`
- `wp_admin_password.txt`
- `wp_user_password.txt`

Keep these files private and never commit them to Git.

### Persistent data directories

Create the directories configured through `DATA_PATH`:

- `${DATA_PATH}/mariadb`
- `${DATA_PATH}/wordpress`

These directories are used to preserve database data and WordPress files.

## 4. Starting the website

Open a terminal in the project directory and run:

```bash
make
```

This command builds the Docker images and starts the services in the background.

To check whether the services are running:

```bash
make ps
```

The following services should be running:

- MariaDB
- WordPress
- NGINX

## 5. Accessing the website

Open the following address in your browser:

```text
https://ahapetro.42.fr
```

The domain must resolve to the IP address of the machine hosting the project.

For local testing, configure the hosts file on the computer from which you access the website.

Add the following entry:

```text
<VM_IP> ahapetro.42.fr
```

Replace `<VM_IP>` with the IP address of the Linux virtual machine. If you access the website from the same machine, you can use `127.0.0.1`.

The website uses a self-signed TLS certificate. Your browser may therefore display a security warning. This is expected in the local development environment.

## 6. WordPress administration

To access the WordPress administration panel, open:

```text
https://ahapetro.42.fr/wp-admin
```

Log in using the WordPress administrator credentials configured for this installation.

The administrator can:

- Create, edit and delete pages.
- Publish and manage posts.
- Manage website users.
- Configure website settings.
- Moderate comments.

A regular WordPress user has limited permissions and cannot access administrator-only functionality.

## 7. Managing the services

The following commands can be used from the project directory.

Check service status:

```bash
make ps
```

View service logs:

```bash
make logs
```

Remove containers and the Docker network while preserving persistent volumes:

```bash
make down
```

Build and start the services again:

```bash
make up
```

## 8. Data persistence

Website files and database data are stored in Docker named volumes backed by host directories.

The host directories are configured through the `DATA_PATH` variable in `srcs/.env`.

The project uses these directories:

- `${DATA_PATH}/wordpress`
- `${DATA_PATH}/mariadb`

The data remains available when containers are stopped, removed or recreated, provided the persistent host directories and volumes are not deleted.

Do not manually delete these directories unless you intentionally want to remove the website and database data.

## 9. Troubleshooting

### Website is not accessible

Check whether all services are running:

```bash
make ps
```

Review service logs:

```bash
make logs
```

Check that the domain resolves to the correct machine IP address and that port 443 is available.

### Browser displays a certificate warning

The project uses a self-signed TLS certificate. A browser warning is expected unless the certificate is explicitly trusted by the client.

### WordPress cannot connect to the database

Check the MariaDB and WordPress logs:

```bash
sudo docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs mariadb wordpress
```

Check that MariaDB is running and that the required configuration and secret files are present.

## 10. Important information

- Only HTTPS port 443 is exposed by the infrastructure.
- HTTP port 80 is not published.
- Database and PHP-FPM ports are available only through the internal Docker network.
- Passwords must be kept private.
- Never share or commit secret files or the `.env` file.
