# Docker on a Mac

Keep this open beside the day 7, day 8 and day 9 labs.

Those labs are written so that the same commands work on Windows and on
macOS. This card covers the places where a Mac behaves differently, the few
commands that exist only here, and the four errors that only Mac users get.

Everything below was run on an Apple Silicon Mac before it was written down,
so the outputs are real. Your version numbers will be higher.

---

## First: the paste that is not a command

This is not Mac-only, but it is the most common way to lose five minutes:

```
$ docker run --name db -e POSTGRES_PASSWORD=dev postgres:16
```

Pasting that gives you:

```
zsh: command not found: $
```

The `$` is not part of the command. Older tutorials print it to mean "type
this at a prompt", the way this course prints nothing. Your own prompt
already ends in `%`. Copy from after the `$`, or copy from these handouts,
which never include it.

The same goes for `#` at the start of a line. In a code block that is a
comment, not something to run.

---

## Terminal, and the keys that are not what you expect

Open **Terminal** from Applications, Utilities, or press Cmd+Space and type
`terminal`. You do not need iTerm, Warp or anything else.

Three keys matter and two of them surprise people:

- **Ctrl+C** stops whatever is running in the foreground. It is Ctrl, not
  Cmd, even on a Mac, even though every other copy-stop-quit key here is Cmd.
  This is the one you need when a container is printing logs at you.
- **Cmd+C** is copy. If you press it expecting a container to stop, nothing
  happens.
- **Cmd+K** clears the screen. `clear` works too.

---

## Starting and stopping Docker Desktop from the terminal

You do not have to go to the menu bar. Docker Desktop installs its own
command:

```bash
docker desktop status
```

```
Name                Value
Status              running
SessionID           b27bc536-32b6-42c5-909e-a3f33814a7cc
```

`Status running` is what you want. If it says anything else, or the command
reports Docker Desktop is not running:

```bash
docker desktop start
```

There is also `docker desktop stop` and `docker desktop restart`. Restart is
the honest first move when Docker has got itself into a state and you cannot
say why. It takes about thirty seconds.

The old way still works and is sometimes quicker:

```bash
open -a Docker
```

---

## Port 5000 and port 7000 are already taken on your Mac

Your Mac listens on both of those before you start. This is AirPlay
Receiver, part of Control Center, and it is on by default:

```bash
lsof -nP -iTCP:5000 -sTCP:LISTEN
```

```
COMMAND   PID     USER   FD   TYPE             DEVICE SIZE/OFF NODE NAME
ControlCe 651 techonsy   12u  IPv4 0xff33e430017f59b9      0t0  TCP *:5000 (LISTEN)
```

`ControlCe` is Control Center. So this fails on a Mac and works on Windows,
which is why you will see it in a tutorial and not understand why it breaks:

```bash
docker run -d --name web -p 5000:80 nginx:alpine
```

```
docker: Error response from daemon: ports are not available: exposing port TCP 0.0.0.0:5000 -> 127.0.0.1:0: listen tcp 0.0.0.0:5000: bind: address already in use
```

Two fixes. The easy one, and the one this course uses, is to pick another
left-hand number: 8080, 8081, 5050, anything above 1024 that nothing else
has. Nothing in these fifteen days needs port 5000.

The other is to turn AirPlay Receiver off: System Settings, General,
AirDrop & Handoff, then switch off **AirPlay Receiver**. Only do that if you
have a reason to want port 5000 specifically.

---

## A failed port bind still leaves a container behind

This one catches everybody once, and the second error hides the first.

When the command above failed, it had already created the container before
it tried to bind the port:

```bash
docker ps -a --filter name=web
```

```
CONTAINER ID   IMAGE          COMMAND                  CREATED                  STATUS    PORTS     NAMES
0fa1bfbd4401   nginx:alpine   "/docker-entrypoint.…"   Less than a second ago   Created             web
```

`Created` means it exists but never started. So when you fix the port and
run the command again, you get a completely different error, about a name:

```
docker: Error response from daemon: Conflict. The container name "/web" is already in use by container "dfd75a1b0f09...". You have to remove (or rename) that container to be able to reuse that name.
```

Nothing new is wrong. Remove the corpse and run your fixed command:

```bash
docker rm -f web
```

Read your errors in order. The port one came first and is the real one.

---

## Your containers are arm64, and some images are not

If your Mac says Apple M1, M2, M3 or M4 under About This Mac, everything you
run is arm64:

```bash
docker run --rm alpine uname -m
```

```
aarch64
```

`aarch64` and `arm64` are two names for the same thing. On an Intel Mac, and
on almost every server you will ever deploy to, that says `x86_64` instead.

Most images you need are built for both and you will never notice. Some
older ones are amd64 only, and then you get this:

```bash
docker run --rm mysql:5.7 uname -m
```

```
docker: Error response from daemon: no matching manifest for linux/arm64/v8 in the manifest list entries: no match for platform in manifest: not found
```

That is not a typo in the image name and not a network problem. The image
genuinely has no arm64 build. Check for yourself:

```bash
docker manifest inspect mysql:5.7 | grep architecture
```

```
            "architecture": "amd64",
            "architecture": "unknown",
```

One real architecture, and it is not yours. Compare with an image that is
built properly:

```bash
docker manifest inspect postgres:16 | grep architecture
```

```
            "architecture": "amd64",
            "architecture": "arm64",
            "architecture": "arm",
```

The fix is to ask for the Intel build and let your Mac emulate it:

```bash
docker run --rm --platform linux/amd64 mysql:5.7 uname -m
```

```
x86_64
```

It works, and it is slower, sometimes a lot slower. Use it when you have no
choice. Nothing in this course needs it: `python:3.12-slim`, `postgres:16`
and `nginx:alpine` all have arm64 builds.

There is a trap on the other side of this. An image you build on your Mac is
an arm64 image. It will not run on an amd64 server. That is day 11's problem
rather than today's, and GitHub Actions builds on amd64 for you, which is one
of the quieter reasons to build images there rather than on your laptop.

---

## Where a named volume actually lives, which is nowhere you can open

Day 7 part 6 makes a volume called `notesdata`. Ask Docker where it is:

```bash
docker volume inspect notesdata --format '{{.Mountpoint}}'
```

```
/var/lib/docker/volumes/notesdata/_data
```

Now try to look:

```bash
ls /var/lib/docker/volumes
```

```
ls: /var/lib/docker/volumes: No such file or directory
```

The path is real, but it is a path inside the Linux virtual machine that
Docker Desktop runs, not a path on your Mac. There is no Finder window for
it. This is true on Windows too, and it is the single most confusing thing
about volumes on a laptop.

To look inside a volume, mount it into a throwaway container and look from
in there:

```bash
docker run --rm -v notesdata:/data alpine ls /data
```

That is the only way, and it works everywhere, which is why it is worth
learning rather than hunting for the folder.

---

## Bind mounts and the folder you are standing in

A bind mount is the other kind: a real folder of yours, inside a container.
The left side has to be a full path, so use `$(pwd)` for the folder you are
in:

```bash
docker run --rm -v "$(pwd)":/data alpine ls /data
```

Note the quotes. They matter on a Mac more than on Linux, because Mac folders
are much more likely to have a space in the name, and `/Users/you/My
Project` without quotes becomes two arguments and a baffling error.

`~` works as shorthand for your home folder: `-v ~/notes:/data`. A bare
relative path like `-v ./notes:/data` works in Compose but not in
`docker run`.

The first time you mount a folder under Desktop, Documents or Downloads,
macOS may ask whether Docker can access it. Say yes. If you say no by
accident, it is in System Settings, Privacy & Security, Files and Folders.

---

## .DS_Store, the file you did not make

Every folder you have opened in Finder has an invisible `.DS_Store` in it.
`ls` does not show it. `ls -a` does. On this teaching machine:

```bash
find /Users/techonsy/Documents -maxdepth 2 -name '.DS_Store'
```

```
/Users/techonsy/Documents/.DS_Store
/Users/techonsy/Documents/Deepak/.DS_Store
```

Day 8 part 1's first Dockerfile ends in `COPY . .`, which copies those into
your image, and `docker build` sends them to the daemon before that whatever
your Dockerfile says. They are small and harmless, but they are noise in an
image that is supposed to contain only your application, which is why day 8's
`.dockerignore` lists it. If you wrote your `.dockerignore` by hand and it is
not in there, add it.

Part 3's finished Dockerfile copies only `app.py`, so by the end of day 8 a
`.DS_Store` cannot reach the image through `COPY` anyway. The line still
earns its place: it keeps the file out of the build context, and you will
write `COPY . .` again in your life.

---

## Reaching your Mac from inside a container

`localhost` inside a container means the container, not your Mac. When a
container needs to reach something running on your Mac itself, Docker
Desktop gives you a name for it:

```bash
docker run --rm alpine getent hosts host.docker.internal
```

```
192.168.65.254    host.docker.internal  host.docker.internal
```

You will not need this in the labs, because day 7 part 5 and day 9 teach you
the better answer: put the containers on the same network and let them find
each other by name. Know it exists so you recognise it in other people's
Compose files.

---

## Docker Desktop has less memory than your Mac

Docker runs Linux inside a virtual machine, and that machine gets a slice of
your RAM, not all of it:

```bash
docker info | grep -E 'Total Memory|CPUs'
```

```
 CPUs: 8
 Total Memory: 3.827GiB
```

This Mac has 8 GB. Docker gets 3.8 of them. That number, not your Mac's
total, is what a container is competing for, and it is why a cluster plus a
monitoring stack plus a database will start failing in ways that look like
bugs in your YAML.

If day 12's cluster will not start, or containers are killed for no visible
reason, raise it: the Docker whale in the menu bar, Settings, Resources,
Memory. Give it 4 GB if you have 8, 8 GB if you have 16. Docker Desktop
restarts when you apply it, which stops every running container.

---

## Opening the app you just published

When a handout says to open `http://localhost:8080` in a browser, you can do
it from the terminal:

```bash
open http://localhost:8080
```

`open` is a Mac command. On Linux it is `xdg-open` and on Windows it is
`start`. `curl` works the same on all three and is what the labs use, because
it shows you the answer in the terminal instead of hiding it in a browser.

---

## docker compose, with a space

On your Mac both of these exist and both work:

```bash
docker compose version
docker-compose version
```

```
Docker Compose version v5.1.0
```

Write the one with the space. `docker-compose` with the hyphen is the old
Python version, kept around so that old scripts keep working; every current
document, and days 9 to 15 of this course, use the space.

---

## When Docker is running but nothing is there

Rare, and worth knowing because it is baffling. Docker can talk to more than
one engine, and a context decides which:

```bash
docker context ls
```

```
NAME              DESCRIPTION                               DOCKER ENDPOINT
colima            colima                                    unix:///Users/techonsy/.colima/default/docker.sock
default           Current DOCKER_HOST based configuration   unix:///var/run/docker.sock
desktop-linux *   Docker Desktop                            unix:///Users/techonsy/.docker/run/docker.sock
```

The `*` is the one you are talking to. If you have ever installed Colima,
Rancher Desktop, Podman or Lima, you have more than one, and containers you
started under one are invisible under another. `docker ps` showing nothing
when you are certain something is running is the symptom.

```bash
docker context use desktop-linux
```

If `docker context ls` shows only `default` and `desktop-linux`, this will
never happen to you. Skip it.

---

## When the disk fills up

Images and volumes are not small, and the Mac never warns you until the
whole disk is full:

```bash
docker system df
```

```
TYPE            TOTAL     ACTIVE    SIZE      RECLAIMABLE
Images          4         2         475.2MB   102.8MB (21%)
Containers      2         1         86.02kB   4.096kB (4%)
Local Volumes   1         0         2.73GB    2.73GB (100%)
Build Cache     0         0         0B        0B
```

Note the volumes line. 2.73 GB, nothing using it, left over from a Postgres
container that was deleted days ago. Deleting a container does not delete
its volume, which is exactly the point of day 7 part 6 and also how laptops
fill up.

To clear what nothing is using:

```bash
docker system prune
```

That removes stopped containers, unused networks and dangling images. It
does **not** touch volumes, which is deliberate: your data survives. To take
the volumes too, when you are sure:

```bash
docker system prune --volumes
```

Read what it lists before you type `y`. Day 9's `notesdata` volume holds the
notes you spent the session making.

Freeing space inside Docker does not always give it back to macOS straight
away. Docker Desktop keeps one big disk image file and shrinks it on its own
schedule. Settings, Resources, Advanced has the size and a **Disk image
location** if you need to see it.

---

## The nuclear option

If Docker Desktop is broken in a way that `docker desktop restart` will not
fix, the whale menu has Troubleshoot, then **Reset to factory defaults**.

This deletes every image, container and volume you have. You then re-pull
tomorrow's images, which is twenty minutes on a good connection and an hour
on the room's. Do it the evening before a session, never during one, and
tell the instructor first.

---

## Quick reference

| What you want | On your Mac |
|---|---|
| Is Docker up | `docker desktop status` |
| Start it | `docker desktop start` or `open -a Docker` |
| Restart it when it is confused | `docker desktop restart` |
| What is using port 8080 | `lsof -nP -iTCP:8080 -sTCP:LISTEN` |
| Open the app in a browser | `open http://localhost:8080` |
| Which architecture am I | `docker run --rm alpine uname -m` |
| Run an Intel-only image | `docker run --platform linux/amd64 ...` |
| Which platforms does an image have | `docker manifest inspect IMAGE \| grep architecture` |
| Look inside a volume | `docker run --rm -v VOL:/data alpine ls /data` |
| Mount the folder I am in | `docker run --rm -v "$(pwd)":/data alpine ls /data` |
| How much RAM Docker has | `docker info \| grep 'Total Memory'` |
| What is eating my disk | `docker system df` |
| Clear the junk | `docker system prune` |
| Which engine am I talking to | `docker context ls` |
