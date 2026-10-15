# Developer documentation

## Prerequisites

<!-- The VM, Debian 12, Docker Engine and the Compose plugin, make, git, and your user in the docker group. -->

## Set up the environment from scratch

<!-- Clone, create srcs/.env from srcs/.env.example, create the four files in secrets/ (openssl rand -hex 16), add the /etc/hosts line, run make. Explain why the database passwords must not be regenerated after the first start. -->

## Build and launch

<!-- What make does step by step (check, dirs, docker compose up -d --build), how the healthcheck and depends_on decide the start order, and how to rebuild a single service. -->

## Manage containers and volumes

<!-- Useful commands, one line each: docker compose ps / logs / exec, docker volume ls / inspect, make down / clean / fclean / re, and what each one deletes. -->

## Where the data lives and how it persists

<!-- The two named volumes and the folders they store into (/home/rozhang/data/mariadb and /wordpress), why data survives make down and a reboot, what fclean removes, and why changing a password after the first start needs extra steps. -->