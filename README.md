# Reserva - CS336 Final Project

## Prerequisites

- **Docker** (with Docker Compose)
- **Maven**
- **JDK 8**

## Building the .war

Before running `./start.sh` for the first time, or any time you change the source code, you need to (re)build the WAR file:

```bash
mvn clean package
```

This compiles the project and produces `target/ROOT.war``Dockerfile.tomcat` in `./start.sh` expects this file to already exist at `target/ROOT.war`. If it's missing or stale, `docker compose up --build` will either fail or deploy an outdated version of the app.

## Running the app

From the project root:

```bash
./start.sh
```

This will:
1. Build the Docker images (MySQL, Tomcat/webapp) and pull phpMyAdmin's image.
2. Start all three containers in the background: **MySQL**, **phpMyAdmin**, and **Tomcat**.
3. Wait until MySQL is actually ready to accept connections before finishing.
4. Print out the URLs and credentials for each service once everything is up.

## Stopping the app

```bash
./stop.sh
```

This will:
1. Run `docker compose down` to stop and remove all three containers.
2. Remove the locally-built images (`train-reservation-mysql:local` and `train-reservation-webapp:local`) so the next `./start.sh` does a clean rebuild.
   - phpMyAdmin's image is *not* removed since it's pulled from Docker Hub, not built locally.

Since seed data lives in `init.sql` (baked into the MySQL image) rather than a live database dump, data does **not** persist across stop/start cycles by design — every `./start.sh` starts from the same clean baseline defined in `init.sql`. This means a fresh `./start.sh` always seeds the `Customer` table with the same baseline data. If you need to add more test data, edit `init.sql` directly and rebuild.


## Services and ports

### URLs

| Service    | URL                          | Notes                          |
|------------|-------------------------------|---------------------------------|
| Tomcat app | http://localhost:8080          | The Reserva web application    |
| phpMyAdmin | http://localhost:8081          | DB admin UI (user: `root` / pass: `rootpassword`) |
| MySQL      | `127.0.0.1:3306`                | user: `root` / pass: `rootpassword` |

### Default test account

| Username | Password |
|----------|----------|
| `jdoe`   | `jdoe`   |


## Submission

### Zipping the project

From the parent directory of `Reserva/`, run the following command:

```bash
zip -r Reserva.zip Reserva/ \
  -x "Reserva/.gitignore" \
  -x "Reserva/README.md" \
  -x "Reserva/docker-compose.yml" \
  -x "Reserva/Dockerfile.tomcat" \
  -x "Reserva/Dockerfile.mysql" \
  -x "Reserva/start.sh" \
  -x "Reserva/stop.sh" \
  -x "Reserva/init.sql" \
  -x "Reserva/.git/*" \
  -x "Reserva/.mvn/*" \
  -x "Reserva/.idea/*" \
  -x "Reserva/target/*"
```

You can verify the contents of the zip file before submitting by running:

```bash
unzip -l Reserva.zip
```

### Generating the schema export (.sql file)

You can submit the `init.sql` file itself as your database schema export

**If you've modified the schema** (e.g. added columns, changed the `Customer` table, added more test data) and want `init.sql` to reflect exactly what's currently running in your container, regenerate using the following command:

```bash
docker exec train_reservation_db mysqldump -uroot -prootpassword --databases train_reservation > init.sql
```

The command above overwrites `init.sql` with a fresh dump of the live database so only do this when meaningful changes were made to the database. If a new init.sql is generated, ensure that the new file is pushed as well in your commit.