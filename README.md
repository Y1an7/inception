*This project has been created as part of the 42 curriculum by rozhang.*

# Inception

## Description

<!-- In 3-5 sentences: what this project builds and why. Name the three services, say what each one does, and how a visitor's request travels from the browser to the database. -->

## Instructions

### Prerequisites

<!-- What must be installed (a Linux VM, Docker Engine with the Compose plugin, make, git), and why the project runs inside a VM. -->

### Configuration

<!-- What a fresh clone lacks (srcs/.env and secrets/) and why they are not in git. How to create them: copy srcs/.env.example, then generate each password with openssl rand -hex 16. The /etc/hosts line for the domain. -->

### Build and run

<!-- Each make target in one line: make, make down, make ps, make logs, make clean, make fclean, make re. Say which ones delete data. -->

### Access

<!-- The site URL, the administration URL (/wp-admin), why the browser shows a certificate warning (a self-signed certificate), and why accepting it is fine here. -->

## Project description

### Use of Docker and the sources in this repository

<!-- What each folder in srcs/requirements contains (Dockerfile, conf, tools), why there is one image per service, and why every image starts from debian:bookworm. -->

### Main design choices

<!-- One or two sentences each, saying what and why: entrypoint scripts that set up once and then exec the service as PID 1; passwords as Docker secrets; a healthcheck so WordPress waits for MariaDB; named volumes stored in /home/rozhang/data; pull_policy: build; TLS 1.2 and 1.3 only; nginx as the only entrance, on port 443. -->

### Virtual Machines vs Docker

<!-- Your own comparison, then why this project uses both. -->

### Secrets vs Environment Variables

<!-- Your own comparison, then what this project keeps in each. -->

### Docker Network vs Host Network

<!-- Your own comparison, then why the subject forbids network: host. -->

### Docker Volumes vs Bind Mounts

<!-- Your own comparison, then why the volumes here are named volumes that store their data in /home/rozhang/data. -->

## Resources

### References

<!-- The documentation you actually used, as links: Docker (Dockerfile and Compose references), nginx, PHP-FPM, MariaDB, WordPress and wp-cli, OpenSSL. -->

### Use of AI

<!-- Which AI tool you used, for which tasks (explanations, first drafts of files, debugging, test checklists...) and for which parts of the project; what you then checked, tested and rewrote yourself, and how. Be specific and honest: chapter IV of the subject asks for it. -->