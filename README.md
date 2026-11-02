*This project has been created as part of the 42 curriculum by rozhang.*

# Inception

## Description

Inception is a system administration project that from the 42 curriculum. Its goal is to build a small, self-contained web infrastructure with Docker Compose, under strict rules: each service runs in its own container, each image is built from its own Dockerfile on Debian, and the whole stack runs inside a virtual machine. 

The result is a WordPress website served over HTTPS at `http://rozhang.42.fr`, made of three containers:

- **NGINX** - the only entry point, on port 443, with TLS 1.2 or 1.3 only.
- **WordPress + PHP-FPM** - runs the website's PHP code.
- **MarisDB** - stores the website's database.

A request travels from the browser to NGINX, which passes PHP pages to WordPress; WordPress reads its content from MarisDB, and the page goes back the same way.

The layers, from the bottom up:

```
Fedora pc at 42 (VirtualBox)
 +-- Debian 12 virtual machine (Docker Engine)
      +-- Private bridge network "inception"
	       +-- nginx		port 443 	the only entry point (HTTPS)
		   +-- wordpress	port 9000	PHP-FPM, reached by nginx
		   +-- mariadb		port 3306	the database, reached by WordPress

Data: two named volumes, stored in /home/rozhang/data, keep the database and the website files across restarts.
```


## Instructions

### Prerequisites

- **A Linux vortual machine** - here Debian 12 in VirtualBox, reachable over SSH. so the project can be edited and run from a termianl (i use VS Code with Remote-SSH).
- **Docker Engine with the Compose Plugin** - installed from Docker's official Debian repository. Check with `docker compose version`.
- **make** - runs the Makefile, which builds and starts the whole stack with one command line.
- **git** - to clone the repository. The project files live inside the VM, not on the host.

The project must run inside a virtual machine, for three reasons:

1.**The subject requires it.**
2.**Administractor rights.** Installing and running Docker, and adding `rozhang.42.fr` to `/etc/hosts`, need root (`sudo`). Students don't have it on the school computers, but they do inside their own VM.
3.**A clean, isolated environment.** The VM is a fresh Debian that i fully control: the stack cannot interfere with the host, an evaluator gets the same environment, and a snapshot can bring it back to a known state.

### Configuration

A fresh clone does not contain `srcs/.env` or `secrets/` folder. This is deliberate: they hold the project's settings and passwords, and anything committed to git is copied into every clone and stays in its hostory for good. Both are listed in `.gitignore`, so git never picks them up (the subject also fails any project with credentials in its repository).

Create them before the first `make`:

```bash
# 1. settings: copy the template, then adjust the values (domain, data path, user name)
cp srcs/.env.example srcs/.env

# 2. passwords: one ramdom value per file
mkdir -p secrects
for f in db_password db_root_password wp_admin_password wp_user_password; do
	openssl rand -hex 16 > secrets/$f.txt
done

# 3. domain: point rozhang.42.fr to this machine
echo "127.0.0.1 rozhang.42.fr" | sudo tee -a /etc/hosts
```

`make` checks that these files exist, and stops with a clear message if one is missing.

> Generate the passwords only once: MariaDb and WordPress store them at thier first start.
> If you change them later, the stored ones no longer match; run `make fclean` to start again from zero.


### Build and run

Every command runs from the repository's root folder.

`make`			Check the condiguration, builds the images if needed, and starts the three containers in the background | keep data
`make down`		Stops and removes the conatiners and the network | keep data
`make ps`		Shows the state of the containers
`make logs`		Follows the logs of all services (`Ctrl+C` stop watching, not the services)
`make clean`	Like `make down`, and also removes the project's images | keep data
`make fclean`	Removes everything: containers, network, images, volumes, **all data**, and Docker's unused cache (asks for your `sudo` password) | deleted
`make re`		`make fclean`, then `make`: a rebuild from zero | deleted

### Access

Website URL: `https://rozhang.42.fr`
Administration panel URL: `https://rozhang.42.fr/wp-admin`

Open them **from inside the VM** (Firefox in the VM window): the domain is defined in the VM's
`/etc/hosts`, and port 443 is published there. Type `https://` in full: nothing answers on
`http://` (port 80), by design.

Two accounts are created at the first start:

- `rozhang`: administrator; password in `secrets/wp_admin_password.txt`
- `writer`: author; password in `secrets/wp_user_password.txt`

**About the certificate warning.** The browser shows *"Warning: Potential Security Risk Ahead"* because the certificate is **self-signed**: NGINX creates it with OpenSSL when its container starts, and no certificate authority has vouched for it, so the browser cannot confirm who the server is. The connection is still encrypted with TLS. Accepting it is safe here, since it is our own server on our own machine (*Advanced… → Accept the Risk and Continue*).
A public website would use a certificate from a recognised authority, such as Let's Encrypt.

## Project description

### Use of Docker and the sources in this repository

Each service is described by its own **Dockerfile**, which Docker turns into an **image**.

Every image starts from `debian:bookworm` (Debian 12, the penultimate stable release, as the subject requires), and nothing is pulled ready-made from Docker Hub. **Docker Compose** (`srcs/docker-compose.yml`) then starts one **container** per image and wires them together: the `inception` network, the two named volumes, and the passwords as Docker secrets.

The **Makefile** is the single entry point: `make` checks the configuration and runs Compose.

```
.
+-- Makefile                  one command to build and start everything
+-- README.md, USER_DOC.md, DEV_DOC.md
+-- .gitignore                keeps srcs/.env and secrets/ out of git
+-- docs/debugging-log.md     the problems met and how they were solved
+-- secrets/                  the passwords (local only, not in git)
+-- srcs/
    +-- docker-compose.yml    the three services, the network, the volumes and the secrets
    +-- .env.example          template of the settings; copy it to .env (not in git)
    +-- requirements/
        +-- mariadb/
        |   +-- Dockerfile            installs MariaDB
        |   +-- .dockerignore         keeps unneeded files out of the build
        |   +-- conf/50-server.cnf    listens on the network, port 3306
        |   +-- tools/entrypoint.sh   first start: creates the database and its users
        +-- wordpress/
        |   +-- Dockerfile            installs PHP-FPM and wp-cli
        |   +-- .dockerignore
        |   +-- conf/www.conf         PHP-FPM listens on port 9000
        |   +-- tools/entrypoint.sh   first start: downloads, configures and installs WordPress
        +-- nginx/
            +-- Dockerfile            installs NGINX and OpenSSL
            +-- .dockerignore
            +-- conf/inception.conf   HTTPS on 443, TLS 1.2/1.3, PHP sent to wordpress:9000
            +-- tools/entrypoint.sh   creates the certificate and the config, then starts NGINX
```

Each entrypoint script does its first-start work only once (it checks whether the work is already done), then hands over to the service itself with `exec`.
The service then runs as the container's main process (PID 1) and stops cleanly.

### Main design choices

- **One entrypoint script per service: first start once, then `exec`.** Each container starts with a small shell script that does the first-start work only if it is not done yet (create the database, install WordPress, create the certificate), then replaces itself with the real service using `exec`. The service becomes PID 1, receives Docker's stop signal directly and shuts down cleanly; no `tail -f` or infinite loop keeps the container alive.

- **Passwords as Docker secrets.** The four passwords are files in `secrets/`, mounted read-only into `/run/secrets/`, and only in the containers that need them. They never appear in an image, in the container's environment, or in git.

- **A healthcheck on MariaDB.** WordPress starts only once `mariadb-admin ping` succeeds (`depends_on` with `condition: service_healthy`), and its entrypoint also waits for the database: a container that is *started* is not necessarily *ready*.

- **Named volumes stored in `/home/rozhang/data`.** The database and the website files live in two named volumes whose data sits in that folder, so they survive `make down`, an image rebuild and a reboot. The MariaDB image keeps `/var/lib/mysql` empty, so a brand-new volume always gets a proper first start.

- **Every image built locally.** `pull_policy: build` makes Compose build each image from its Dockerfile, instead of downloading the official image with the same name from Docker Hub Every image starts from `debian:bookworm` and is tagged `inception`, never `latest`.

- **NGINX as the only entrance: port 443, TLS 1.2 and 1.3 only.** Only NGINX publishes a port. It encrypts every connection and forwards PHP requests to `wordpress:9000` over FastCGI; MariaDB and PHP-FPM are reachable only inside the `inception` network.

- **A restart policy.** `restart: unless-stopped` brings a crashed container back automatically, and brings the whole stack back after a reboot.

### Virtual Machines vs Docker

A VM emulates a whole computer: its own kernel, memory reserved for it, minutes to boot, gigabytes on disk, and strong isolation.

A container is an isolated process running on the host's kernel (namespaces limit what it can see, cgroups what it can use): it starts in seconds and weighs megabytes, but the kernel is shared.

Here, both are used, one inside the other. The VM, because the subject requires it and because it gives me root, which I do not have on the school computers; I also used VirtualBox snapshots to return to a known-good state.

Docker, inside the VM, so that each service runs in its own container.

### Secrets vs Environment Variables

Environment variables are passed down to every child process, appear in `docker inspect`, and leak easily into logs and error messages.

A Compose secret is a file mounted read-only at `/run/secrets/<name>`: it is not in the image, not in the environment, and present only in the containers that list it.

Here, the four passwords are secrets, settings that are not secret (domain, user names, paths) live in `srcs/.env`. Both stay out of git: `.gitignore` excludes them.

### Docker Network vs Host Network

A bridge network is a private virtual network: each container gets its own address, containers find each other by name through Docker's DNS, and nothing is reachable from outside unless a port is published.

With `network: host`, a container shares the host's network stack: no isolation, every listening port is exposed, and two services cannot use the same port.

Here, one bridge network, `inception`, and a single published port, 443. Inside it, NGINX reaches `wordpress:9000` and WordPress reaches `mariadb:3306` by name.

### Docker Volumes vs Bind Mounts

A bind mount maps a host path straight into a container: it depends on the host's folder layout, and Docker does not manage it. A named volume is a storage object that Docker manages (`docker volume ls`, `inspect`, `rm`), referred to by name, with a driver and options.

One difference I met myself: Docker copies an image's content into a new, empty named volume, while a bind mount never does.

Here, named volumes, as the subject requires, whose `local` driver keeps the data in
`/home/rozhang/data` (the subject's second requirement), while the services only ever see a name. Because of the copy behaviour above, the MariaDB image keeps `/var/lib/mysql` empty, so a fresh volume always gets a proper first start.

## Resources

### References

`https://www.reddit.com/r/docker/comments/1pldkns/understanding_entrypointsh/`
`https://aws.amazon.com/fr/compare/the-difference-between-docker-images-and-containers/`
`https://www.geeksforgeeks.org/devops/what-is-docker-volume/`
`https://docs.docker.com/engine/daemon/`
`https://www.pulumi.com/topics/secrets-and-security/what-are-docker-configs/`
Claude Opus5.5
Gemini Auto

### Use of AI

I used AI assistants throughout the project: mainly Claude (Anthropic, Claude Opus 5.5), and
Gemini (Google) for quick questions.

- **Learning the concepts.** Explanations of images, containers, PID 1, volumes, networks, TLS and secrets, gathered in an HTML study notebook with a line-by-line explanation of each file.

- **Debugging.** I shared my terminal output and we found the causes together: curly quotes in a script, anonymous MariaDB accounts blocking a login, a missing `.gitignore` that let password files into a commit, and a MariaDB image whose default data directory was copied into every new volume.

- **Checks.** An audit script that tests the subject's rules.

Every file was run and tested on my own VM, and I can explain each line.