# Developer documentation

This file explains how to set up, build, run and maintain the Inception stack. For what the project is, see `README.md`; for day-to-day use, see `USER_DOC.md`.

## Prerequisites

- A **Debian 12 virtual machine** (here in VirtualBox), with SSH access and `sudo` rights.
- **Docker Engine** and the **Compose plugin**, installed from Docker's official Debian repository.
- **make**, **git** and **openssl**.
- Your user in the `docker` group, so that Docker commands work without `sudo`:

```bash
sudo usermod -aG docker "$USER"   # then log out and back in
docker version && docker compose version
```

## Set up the environment from scratch

```bash
# 1. get the code
git clone <repository-url> ~/inception && cd ~/inception

# 2. settings: copy the template, then adjust the values if needed
cp srcs/.env.example srcs/.env

# 3. passwords: four random values, one per file
mkdir -p secrets
for f in db_password db_root_password wp_admin_password wp_user_password; do
    openssl rand -hex 16 > secrets/$f.txt
done

# 4. domain: point rozhang.42.fr to this machine
echo "127.0.0.1 rozhang.42.fr" | sudo tee -a /etc/hosts

# 5. build and start
make
```

`srcs/.env` and `secrets/` are listed in `.gitignore` and must never be committed. As a second safety net, a local git hook can refuse any commit that contains them (hooks live in `.git/`, so they are not part of the repository; create it once per clone):

```bash
cat > .git/hooks/pre-commit <<'HOOK'
#!/bin/sh
if git diff --cached --name-only | grep -qE '^(secrets/|srcs/\.env$)'; then
    echo "pre-commit: refusing, a secret file is staged" >&2
    exit 1
fi
HOOK
chmod +x .git/hooks/pre-commit
```

**Generate the passwords only once.** At the first start, MariaDB stores the database passwords, and WordPress writes its own copy into `wp-config.php`. Both are kept in the volumes, and the first-start scripts never run again. If the files in `secrets/` change afterwards, they no longer match what was stored, and WordPress cannot connect. To change a password, start again from zero with `make fclean && make` (this deletes all data).


## Build and launch

`make` runs three steps:

1. **`check`**: stops with a clear message if `srcs/.env` or one of the four secret files is missing.
2. **`dirs`**: creates `/home/rozhang/data/mariadb` and `/home/rozhang/data/wordpress` if they do not exist.
3. **`docker compose -f srcs/docker-compose.yml up -d --build`**: builds the image (only the layers that changed), creates the network and the volumes if needed, and starts the containers in the background.

The start order is decided in `docker-compose.yml`:

- **MariaDB** starts first. Its healthcheck runs `mariadb-admin ping` every 5 seconds; the container becomes *healthy* when the database answers.

- **WordPress** waits for that (`depends_on` with `condition: service_healthy`). Its entrypoint also waits for the database, then, on the first start only, downloads 
WordPress, writes `wp-config.php`, installs the site and creates the two users.

- **NGINX** starts after WordPress. Its entrypoint creates the TLS certificate and its
  configuration for the domain, checks it with `nginx -t`, then starts NGINX.

Check the result:
```bash
make ps            # mariadb (healthy), wordpress, nginx: Up
curl -sk -o /dev/null -w '%{http_code}\n' https://rozhang.42.fr   # 200
```

To rebuild a single service after editing its files, for example NGINX's configuration:
```bash
docker compose -f srcs/docker-compose.yml up -d --build nginx
```

## Manage containers and volumes

`make ps` | State of the three containers
`make logs` | Follow the logs of every service (`Ctrl+C` stops watching, not the services)
`docker logs mariadb 2>&1 \| head -20` | The first lines of one service's log, where start-up errors appear
`docker exec -it wordpress bash` | Open a shell inside a running container (`exit` to leave)
`docker exec wordpress wp user list --allow-root` | Run a WP-CLI command; here, list the WordPress users
`docker exec -it mariadb mariadb -u root -p` | Open the MariaDB console (password in `secrets/db_root_password.txt`)
`docker volume ls` | List the volumes: `mariadb_data`, `wordpress_data`
`docker volume inspect mariadb_data` | A volume's details, including the folder it stores into
`docker network inspect inception` | The network and the containers attached to it
`make down` | Remove the containers and the network; data kept
`make clean` | The same, and remove the images; data kept
`make fclean` | Remove everything, **including all data** (asks for `sudo`)
`make re` | `make fclean`, then `make`; **data deleted**

## Where the data lives and how it persists

`mariadb_data` | `/var/lib/mysql`: MariaDB's data | `/home/rozhang/data/mariadb`
`wordpress_data` | `/var/www/html`: WordPress's files (NGINX reads them too, read-only) | `/home/rozhang/data/wordpress`

Containers are disposable: everything that must last is written to these two volumes, whose data sits on the VM's disk. That is why the data survives `make down`, a rebuild of the images and a reboot of the VM (Docker restarts the containers by itself, thanks to `restart: unless-stopped`).

Only `make fclean` (and `make re`) deletes it: it removes the volumes and runs `sudo rm -rf` on the two folders.

The MariaDB image keeps `/var/lib/mysql` empty on purpose. Docker copies an image's content into a new, empty volume, so a default database left there by the Debian package would be copied in, and the first-start script would be skipped.

Not persistent: the TLS certificate lives inside the NGINX container, and a new one is created with each new container.

Changing a password after the first start: see *Set up the environment from scratch* above.