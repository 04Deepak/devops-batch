# Day 7 Lab: Running containers

Everything so far happened on a server you logged into. Today everything
happens on your own laptop.

You should have Docker Desktop installed and three images pulled, from
`install.md`. If you do not, say so now rather than in twenty minutes.

If your laptop is a Mac, take `mac.md` as well and keep it beside this one.
It covers the places where a Mac behaves differently from the Windows
laptops in the room, including two ports that are already taken before you
start. It is the same card for days 7, 8 and 9.

---

## Part 1: What a container is, by running one

```bash
docker run hello-world
```

```
Hello from Docker!
This message shows that your installation appears to be working correctly.
```

Something ran, printed, and stopped. Where is it now?

```bash
docker ps
```

```
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

Empty. `docker ps` shows running containers, and that one has finished. Ask
for everything instead:

```bash
docker ps -a
```

```
CONTAINER ID   IMAGE         COMMAND    CREATED          STATUS                      PORTS     NAMES
3f8a1b2c4d5e   hello-world   "/hello"   30 seconds ago   Exited (0) 29 seconds ago             vibrant_curie
```

It is still there, in state `Exited (0)`. Zero means it finished without an
error, the same convention as yesterday's `echo $?`.

Two words you need to keep apart from now on:

- An **image** is the recipe. It does not run. `python:3.12-slim` is an
  image.
- A **container** is one running instance of a recipe. You can start twenty
  containers from one image.

```bash
docker image ls
```

```
REPOSITORY    TAG          IMAGE ID       CREATED        SIZE
nginx         alpine       8ba9f6a0e8e9   2 weeks ago    52.5MB
postgres      16           4e4b6e2a1f3c   3 weeks ago    438MB
python        3.12-slim    c7f1c6b5d8e2   3 weeks ago    125MB
hello-world   latest       f1f77a0f96b7   8 months ago   10.1kB
```

---

## Part 2: A container you can talk to

```bash
docker run -d --name web nginx:alpine
```

```
9c4f2e8a7b1d3f5a6c8e0b2d4f6a8c0e2b4d6f8a0c2e4b6d8f0a2c4e6b8d0f2a
```

That long string is the container's id; you will not type it again, which is
why `--name` exists.

```bash
docker ps
```

```
CONTAINER ID   IMAGE          COMMAND                  CREATED         STATUS         PORTS     NAMES
9c4f2e8a7b1d   nginx:alpine   "/docker-entrypoint.…"   5 seconds ago   Up 4 seconds   80/tcp    web
```

Running this time, because nginx keeps serving instead of printing and
exiting. Two new flags:

- `-d` means detached: run in the background and give me my prompt back.
  Without it, the container's output takes over your terminal.
- `--name web` gives it a name you choose.

Now try to reach it:

```bash
curl http://localhost:80
```

```
curl: (7) Failed to connect to localhost port 80 after 0 ms: Couldn't connect to server
```

Day 4's refused message, on your own laptop. The container is running and
nginx is listening on port 80 **inside** the container. Nothing connects
that to port 80 on your laptop.

Look again at the `PORTS` column: it says `80/tcp`, not `0.0.0.0:80->80/tcp`.
It is listening, but not published.

---

## Part 3: Publishing a port

Remove the container and run it again, with a port mapping:

```bash
docker rm -f web
docker run -d --name web -p 8080:80 nginx:alpine
docker ps
```

```
CONTAINER ID   IMAGE          COMMAND                  CREATED         STATUS         PORTS                  NAMES
a1b2c3d4e5f6   nginx:alpine   "/docker-entrypoint.…"   3 seconds ago   Up 2 seconds   0.0.0.0:8080->80/tcp, [::]:8080->80/tcp   web
```

The `PORTS` column changed, and that is the whole lesson. The `[::]` half is
the same mapping for IPv6; ignore it.

```bash
curl http://localhost:8080
```

```
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
```

Read `-p 8080:80` in the right order, because everyone gets it backwards
once: **outside:inside**. Port 8080 on your laptop goes to port 80 in the
container. The left number is yours to choose; the right number is whatever
the program inside listens on.

Open `http://localhost:8080` in your browser too. It is a real web server.

---

## Part 4: Logs and getting inside

Ask what the container has printed:

```bash
docker logs web
```

```
/docker-entrypoint.sh: /docker-entrypoint.d/ is not empty, will attempt to perform configuration
/docker-entrypoint.sh: Configuration complete; ready for start up
2026/12/16 09:14:22 [notice] 1#1: start worker processes
172.17.0.1 - - [16/Dec/2026:04:51:52 +0000] "GET / HTTP/1.1" 200 896 "-" "curl/8.7.1" "-"
```

The last line is your `curl` arriving, with the version of curl you have
rather than this one. Refresh the browser and run
`docker logs web` again; a new line appears.

Follow them live, like day 3's `journalctl -f`:

```bash
docker logs -f web
```

Ctrl+C to stop watching. Same key, same meaning as day 3.

Now get a shell **inside** the container:

```bash
docker exec -it web sh
```

Your prompt changes to something like `/ #`. You are now inside. Look
around with day 1's commands:

```bash
ls
pwd
cat /etc/os-release
```

```
NAME="Alpine Linux"
ID=alpine
```

Alpine, not Ubuntu, even though your laptop is neither. The container brings
its own operating system files. Find nginx's page and change it:

```bash
echo "<h1>Changed from inside the container</h1>" > /usr/share/nginx/html/index.html
exit
```

```bash
curl http://localhost:8080
```

```
<h1>Changed from inside the container</h1>
```

`-it` is two flags: `-i` keeps input open, `-t` gives you a terminal. You
will type `-it` for the rest of your career without thinking about it.

---

## Part 5: Containers are disposable

Destroy it and start again:

```bash
docker rm -f web
docker run -d --name web -p 8080:80 nginx:alpine
curl http://localhost:8080
```

```
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
```

Your change is gone. Not broken, gone: you edited a file inside a container,
and then you deleted that container. The image never changed.

This is the most important idea of the day. **A container's filesystem dies
with the container.** Everything you do inside one is temporary unless you
arrange otherwise, which is the next part.

---

## Part 6: Keeping data with a volume

Run a database, the thing that most obviously must not forget:

```bash
docker run -d --name db -e POSTGRES_PASSWORD=dev -v notesdata:/var/lib/postgresql/data postgres:16
docker ps
```

Two new flags:

- `-e` sets an environment variable inside the container.
  `POSTGRES_PASSWORD` is required by this image, and it will refuse to start
  without it.
- `-v notesdata:/var/lib/postgresql/data` creates a named volume called
  `notesdata` and mounts it at that path inside. Postgres keeps its data
  there, so now the data lives outside the container.

Write something:

```bash
docker exec -it db psql -U postgres -c "CREATE TABLE things (name TEXT); INSERT INTO things VALUES ('it survived');"
```

```
CREATE TABLE
INSERT 0 1
```

Two statements, two confirmations. Read it back:

```bash
docker exec -it db psql -U postgres -c "SELECT * FROM things;"
```

```
    name
-------------
 it survived
(1 row)
```

Now destroy the container completely and make a new one on the same volume:

```bash
docker rm -f db
docker run -d --name db -e POSTGRES_PASSWORD=dev -v notesdata:/var/lib/postgresql/data postgres:16
docker exec -it db psql -U postgres -c "SELECT * FROM things;"
```

```
    name
-------------
 it survived
(1 row)
```

The container was deleted and the data is still there. That is what a volume
is for, and it is why Part 5's nginx change disappeared and this one did
not.

```bash
docker volume ls
```

```
DRIVER    VOLUME NAME
local     notesdata
```

---

## Stretch task

Run two nginx containers at once, on two different ports of your laptop,
serving different pages.

1. Start `web1` on port 8081 and `web2` on port 8082.
2. Use `docker exec` to change each one's `index.html` so you can tell them
   apart.
3. Prove both answer differently with `curl`.
4. Then explain, in one sentence, why you cannot give them both port 8081.

Question 4 is day 4's `Address already in use`, wearing Docker's clothes.

---

## Catch-up block

Missed today? This leaves you where day 8 starts, with the images present
and a container running.

```bash
docker pull nginx:alpine
docker pull postgres:16
docker pull python:3.12-slim
docker rm -f web db 2>/dev/null
docker run -d --name web -p 8080:80 nginx:alpine
docker run -d --name db -e POSTGRES_PASSWORD=dev -v notesdata:/var/lib/postgresql/data postgres:16
docker ps
curl http://localhost:8080
```

You should see two containers running and nginx's welcome page. Then work
Part 1 to Part 6 above, especially Part 5 and 6, because day 9 assumes you
know the difference.

---

## Reset block

Stop and remove everything from today, leaving the images alone:

```bash
docker rm -f web web1 web2 db 2>/dev/null
docker ps -a
```

```
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

An empty list is the clean state. To remove the volume too, and lose its
data on purpose:

```bash
docker volume rm notesdata
```

Do not run `docker system prune -a`. It deletes every image you downloaded
last night, and you will spend tomorrow morning downloading them again.

---

## If you see this error, do this

```
Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?
```
Docker Desktop is not started. Open the app and wait for the whale to settle.

```
docker: Error response from daemon: Conflict. The container name "/web" is already in use by container "aef62f5d4a6d...". You have to remove (or rename) that container to be able to reuse that name.
```
You already have one with that name, probably from an earlier step.
`docker rm -f web`, then run your command again. Note that it tells you
exactly what to do, in the last sentence.

```
docker: Error response from daemon: failed to set up container networking: driver failed programming external connectivity on endpoint web: Bind for 0.0.0.0:8080 failed: port is already allocated
```
Something else is already on that port of your laptop. `docker ps` to see
whether it is another container; otherwise pick a different left-hand
number.

```
curl: (7) Failed to connect to localhost port 8080 after 0 ms: Couldn't connect to server
```
Day 4's card, questions 1 to 3. Is the container running (`docker ps`)? Does
its `PORTS` column show `0.0.0.0:8080->`? If not, you forgot `-p`.

```
Error: Database is uninitialized and superuser password is not specified.
       You must specify POSTGRES_PASSWORD to a non-empty value for the
       superuser. For example, "-e POSTGRES_PASSWORD=password" on "docker run".
```
Postgres will not start without `-e POSTGRES_PASSWORD=...`. Add it. The
message even shows you the flag.

```
Error response from daemon: No such container: web
```
It is not there, usually because you removed it or never started it.
`docker ps -a` shows everything, including stopped ones.

---

## Homework

1. Run an nginx container named `homework` on port 8090.
2. Use `docker exec` to replace its homepage with your name, and prove it
   with `curl`.
3. Remove the container, start a new one with the same name and port, and
   `curl` again. Write down what happened to your name and why.
4. Run a Postgres container with a volume called `homeworkdata`, create a
   table, put one row in it, remove the container, start a new one on the
   same volume, and show the row is still there.
5. Bring your answer to question 3 to the next session, in one sentence.

Question 3 and question 4 are the same lesson from opposite sides, and day 9
depends on you knowing which is which.
