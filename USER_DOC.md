# User documentation

This guide is for anyone who runs or administers the Inception stack. All commands are typed in a terminal **inside the VM**, from the project folder (`~/inception`).

## What this stack provides

Three services, each in its own container:

- **A website, WordPress**: where pages and posts are written and published.
- **A web server, NGINX**: the only way in. It answers on port 443, over HTTPS only, and encrypts every connection.
- **A database, MariaDB**: stores everything the website needs (posts, users, settings). It cannot be reached from outside; only WordPress talks to it.

Their data is kept in `/home/rozhang/data`, so nothing is lost when the services stop.

## Start and stop

`make`      | Starts the three services (the first time takes a few minutes)
`make down` | Stops them; **all data is kept**
`make ps`   | Shows whether they are running

Do not use `make fclean` or `make re` unless you want to **erase all data** and start again from zero.

## Access the website and the administration panel

1. In the VM, open Firefox and go to `https://rozhang.42.fr` (type `https://` in full; nothing answers on `http://`).
2. Firefox shows *"Warning: Potential Security Risk Ahead"*. This is expected: the certificate was created by the server itself (self-signed), not by a known authority. The connection is still encrypted. Click **Advanced…**, then **Accept the Risk and Continue**.
3. The administration panel is at `https://rozhang.42.fr/wp-admin`:

`rozhang` | administrator | `secrets/wp_admin_password.txt`
`writer`  | author        | `secrets/wp_user_password.txt`

**Changing a password:**

- **A WordPress user** (`rozhang`, `writer`): change it in the administration panel (*Users → Profile*), then write the new one into its file so the file stays accurate.
- **A database password**: MariaDB and WordPress store these at the first start, so editing the files later breaks the connection. To change them, start again from zero: `make fclean`, write new files, then `make`. This **erases all data**.

These files are never committed to git (they are listed in `.gitignore`): anyone with access to
the repository would get them, and they would stay in its history for good.

## Credentials

All passwords are in the `secrets/` folder of the project, one per file:

`secrets/wp_admin_password.txt` | the WordPress administrator, `rozhang`
`secrets/wp_user_password.txt`  | the second WordPress user, `writer`
`secrets/db_password.txt`       | the database user that WordPress uses, `wpuser`
`secrets/db_root_password.txt`  | the database administrator, `root`

To read one: `cat secrets/wp_admin_password.txt`

## Check that the services run correctly

```bash
make ps
```

All three are `Up`, and `mariadb` shows `(healthy)`.

```bash
curl -sk -o /dev/null -w '%{http_code}\n' https://rozhang.42.fr
```

Prints `200`: the website answers.

```bash
docker logs mariadb 2>&1 | grep -m1 'ready for connections'
docker logs wordpress 2>&1 | grep -m1 'ready to handle connections'
```