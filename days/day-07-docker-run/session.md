# Day 7 Session: Running containers

**Student handout:** `lab.md`. **Install guide:** `install.md`, given out on
day 6 to be done the night before. **Mac card:** `mac.md`, handed to the Mac
users on day 7 and used again on days 8 and 9.

Today the course moves from the server to their laptops. Expect setup
friction for the first time since day 1, and budget for it.

---

## Before the room arrives

- [ ] Ask, by a show of hands at the very start, who pulled the three
      images last night. If more than two or three did not, change the plan:
      start the pulls immediately in the background and teach Part 1 and 2
      while they download, rather than hitting it mid-lab.
- [ ] Have the Docker Desktop links ready again for whoever did not
      install.
- [ ] Know your fallback for a laptop that cannot run Docker Desktop at
      all: they pair with a neighbour today, and you decide before day 12
      whether they get a namespace on your cluster.
- [ ] Have `install.md`'s verification command on screen as people arrive:
      `docker version`, and they should see a `Server` section.
- [ ] Count the Macs and hand those people `mac.md`. Ask the Mac users to
      read its first two sections before the lab starts: the `$` paste and
      the ports that AirPlay Receiver already holds. Both cost about five
      minutes each if they meet them cold mid-lab.

---

## 15 min: Recap

Homework was the GitHub loop plus the image pulls. Check the pulls first,
since the session depends on them, then ask one student to show their
repository on the projector.

Then say what changes today: nothing happens on the server. Everything is on
their own machine. The server comes back on day 12 for whoever needs it.

---

## 45 min: Concept and live demo

Start with the problem, in their own experience: on day 5 they ran the
application on the server, where Python and Postgres happened to be
installed. What happens when the next machine does not have them, or has the
wrong versions? That is the question containers answer.

The two words, written on the board and left there all day:

- An **image** is the recipe. It does not run.
- A **container** is one running instance of a recipe.

Then type, narrating each flag as you add it:

```bash
docker run hello-world
docker ps
docker ps -a
docker run -d --name web nginx:alpine
docker ps
curl http://localhost:80
```

That `curl` fails, on purpose, in front of them:

```
curl: (7) Failed to connect to localhost port 80 after 0 ms: Couldn't connect to server
```

Day 4's refused message on their own laptop. Ask the room which card
question that is. Then show the `PORTS` column saying `80/tcp` and explain:
it is listening inside the container, and nothing joins that to their
laptop.

```bash
docker rm -f web
docker run -d --name web -p 8080:80 nginx:alpine
docker ps
curl http://localhost:8080
```

Now `PORTS` reads `0.0.0.0:8080->80/tcp`. Say the mapping out loud as
**outside colon inside**, and say that everyone gets it backwards once.

Finish the slot with `logs` and `exec`, tying both to day 3:
`docker logs -f` is `journalctl -f`, and `docker exec -it web sh` puts them
back in day 1's shell, inside somebody else's operating system.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 6.

Pace markers:

- 20 min in, nginx running and reachable on 8080.
- 40 min in, through Part 4, having been inside a container.
- 55 min in, into Part 6, the volume. **Part 5 and 6 are the session.** If
  you are short of time, cut Part 4's browser detour, not these.

Watch for:

- Docker Desktop not started. The daemon error is the first thing they see
  and it reads like a catastrophe.
- `-p 80:8080` instead of `-p 8080:80`. Ask them to read it as
  outside:inside and they fix it themselves.
- Students who think `docker exec` is how you install things permanently.
  Part 5 answers them; let them get there.
- Anyone who runs `docker system prune -a` because a blog said to. It
  deletes last night's downloads and costs them the afternoon.
- Postgres taking 10 to 15 seconds before it will accept a connection in
  Part 6. Students will declare it broken at second four. Tell them to wait,
  and note that this exact impatience becomes a real bug on day 9.

Fast third: two nginx containers on two ports, then the question about why
they cannot share a port.

---

## 25 min: Breakage clinic

### Breakage 1: port is already allocated

With something already on 8080:

```bash
docker run -d --name web2 -p 8080:80 nginx:alpine
```

```
docker: Error response from daemon: failed to set up container networking: driver failed programming external connectivity on endpoint web2: Bind for 0.0.0.0:8080 failed: port is already allocated
```

A long message with the answer at the very end. Teach them to read the last
clause first: `port is already allocated`.

Then find out who has it, rather than guessing:

```bash
docker ps
```

Say it explicitly: this is day 4's `Address already in use`, in Docker's
words. Same problem, same fix, different wrapping. They will meet it a third
time on day 13.

The Mac users can get a second, different message for the same problem, and
it is worth showing them both. When the port is held by something outside
Docker, the daemon refuses earlier and words it another way:

```
docker: Error response from daemon: ports are not available: exposing port TCP 0.0.0.0:5000 -> 127.0.0.1:0: listen tcp 0.0.0.0:5000: bind: address already in use
```

Ports 5000 and 7000 are held on every Mac by AirPlay Receiver, so a Mac user
following any tutorial that uses port 5000 hits this on their first command.
Worse, the failed bind still leaves the container behind in `Created`, so
their next attempt fails with a name conflict instead and they chase the
wrong error. Show `docker ps -a` and `docker rm -f` as the pair that clears
it. It is all in `mac.md`; the point of showing it live is that they stop
believing a second error means a second problem.

### Breakage 2: the container that exits immediately

```bash
docker run -d --name quick ubuntu:24.04
docker ps
```

Nothing. The container is not there.

```bash
docker ps -a
```

```
CONTAINER ID   IMAGE          COMMAND       CREATED          STATUS                     PORTS     NAMES
8f2a... ubuntu:24.04   "/bin/bash"   4 seconds ago    Exited (0) 3 seconds ago             quick
```

`Exited (0)`. Nothing went wrong. Ask the room why it stopped.

The answer, and it is the idea they need for day 12: a container runs
exactly one program, and lives exactly as long as that program does. `bash`
with nothing to read exits immediately, so the container does too. nginx
keeps serving, so its container keeps running.

Prove it by giving it something to do:

```bash
docker run -d --name quick ubuntu:24.04 sleep 300
docker ps
```

Now it stays. On day 12 this returns as `CrashLoopBackOff`, which is
Kubernetes noticing the same thing over and over.

### Breakage 3: the data that was never there

Reproduce Part 5 deliberately, because many will have rushed past it:

```bash
docker exec web sh -c 'echo "<h1>My important work</h1>" > /usr/share/nginx/html/index.html'
curl http://localhost:8080
docker rm -f web
docker run -d --name web -p 8080:80 nginx:alpine
curl http://localhost:8080
```

The work is gone. Then show the same experiment with a volume, from Part 6,
and let the contrast make the point:

```bash
docker exec db psql -U postgres -c "SELECT * FROM things;"
```

```
    name
-------------
 it survived
(1 row)
```

Close with the rule for the rest of the course: **anything inside a
container that you want to keep has to be on a volume.** Tomorrow they build
their own image, and the day after they will wire the application to a
database using exactly this.

---

## 20 min: Homework brief and questions

Homework is the nginx change-and-destroy, and the Postgres volume that
survives. Question 3 and 4 are the same lesson from opposite sides.

Tell them tomorrow needs nothing new installed, which will be a relief after
today.

Point forward: tomorrow they stop running other people's images and build
one of their own, from the application they pushed to GitHub on day 6.
