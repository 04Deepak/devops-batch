# Day 7: Installing Docker Desktop

Do this **the night before day 7**, not in the session. If it goes wrong,
tell the instructor the same evening.

---

## macOS

1. Find out which Mac you have: Apple menu, **About This Mac**. If it says
   **Apple M1**, **M2**, **M3** or **M4**, you want the Apple Silicon
   download. If it says **Intel**, you want the Intel one. They are
   different files and the wrong one will not run.
2. Download Docker Desktop from docker.com for your chip.
3. Open the `.dmg`, drag Docker to Applications, then open it from
   Applications.
4. It asks for your password once, to install a helper. That is expected.
5. Wait for the whale icon in the menu bar at the top of the screen to stop
   animating.

## Windows

1. You need Windows 10 64-bit or Windows 11.
2. Download Docker Desktop from docker.com.
3. Run the installer and leave **"Use WSL 2 instead of Hyper-V"** ticked.
4. Restart when it asks. It really does need the restart.
5. Open Docker Desktop from the Start menu and wait for it to say
   **Engine running**.

If the installer complains that virtualization is disabled, it has to be
switched on in your computer's BIOS, which is a different setting on every
make of laptop. Tell the instructor tonight rather than tomorrow morning;
this is the one setup problem that cannot be solved in five minutes.

---

## Check it worked

Open Terminal on macOS, or **Windows Terminal** on Windows (not Git Bash
today), and run:

```bash
docker version
```

You want to see two sections, `Client` and `Server`. The `Server` section is
the part that matters:

```
Server: Docker Desktop
 Engine:
  Version:          29.5.2
  API version:      1.53 (minimum version 1.24)
  Go version:       go1.25.7
```

Your version numbers will be higher than these. What matters is that a
`Server` section appears at all.

If you see this instead:

```
Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?
```

Docker Desktop is installed but not started. Open the application and wait
for the whale to settle.

Then run one container, to prove the whole path works:

```bash
docker run hello-world
```

```
Hello from Docker!
This message shows that your installation appears to be working correctly.
```

## Then pull tomorrow's images

Still the night before, on your own internet rather than the room's:

```bash
docker pull python:3.12-slim
docker pull postgres:16
docker pull nginx:alpine
```

Each ends with a line like:

```
Status: Downloaded newer image for python:3.12-slim
```

Check all three arrived:

```bash
docker image ls
```

```
REPOSITORY   TAG          IMAGE ID       CREATED        SIZE
nginx        alpine       8ba9f6a0e8e9   2 weeks ago    52.5MB
postgres     16           4e4b6e2a1f3c   3 weeks ago    438MB
python       3.12-slim    c7f1c6b5d8e2   3 weeks ago    125MB
```

Three rows. Sizes will differ a little. If any row is missing, pull it
again.
