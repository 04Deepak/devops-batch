# Days 7 and 8 practical: Docker

Ten tasks on running containers and building an image worth publishing.
Pass mark 7.

This paper poses no tasks inside itself. The candidate works in their own
terminal, with their own `docker` commands, in their own `notes-app` clone.
The image only looks at what they left behind: the running containers, the
named volume, the Dockerfile on disk, and the image they built.

## Build it

```
docker build -t devops-docker-test tests/docker-days-7-8
```

Every laptop needs the image. Either build it on each one from this
repository, or push it once to a registry everybody can pull from.

## Give the candidates the wrapper

The run command needs three mounts and a host alias, which is too much to
retype. Hand out `exam78.sh`, which they save next to their clone:

```
curl -fsSL https://raw.githubusercontent.com/04Deepak/devops-batch/main/tests/docker-days-7-8/exam78.sh -o exam78.sh
chmod +x exam78.sh
```

Then, from inside their `notes-app` clone:

```
export STUDENT=priya
./exam78.sh
./exam78.sh check
```

Practice mode, for revision afterwards:

```
EXAM_MODE=practice ./exam78.sh
EXAM_MODE=practice ./exam78.sh solution 4
```

Without the wrapper, the whole command is one line:

```
docker run --rm -e STUDENT=priya -v /var/run/docker.sock:/var/run/docker.sock -v "$PWD":/work --add-host=host.docker.internal:host-gateway devops-docker-test check
```

## What each mount is for

| Mount or flag | Why |
|---|---|
| `-v /var/run/docker.sock:...` | so it can see the containers, volumes and images they made |
| `-v "$PWD":/work` | so it can read the Dockerfile and .dockerignore they wrote |
| `--add-host=host.docker.internal:host-gateway` | so it can reach the ports they published |

Mounting the Docker socket gives this container control of the candidate's
Docker. It is their own laptop and the image is forty lines of shell they
can read, but it is worth saying out loud rather than having somebody
notice it later.

## What it covers

Day 7: nginx published on 8091, changing its page from inside with
`docker exec`, Postgres on a named volume called `examdata`, and proving
the data outlives the container by destroying it and coming back to the
same volume.

Day 8: a two-stage Dockerfile on a slim base, a non-root `USER` with
`requirements.txt` copied before the code, a `.dockerignore` that excludes
`.git` and `.env`, an image tagged `exam-notes:v1` under 400MB, that image
actually reporting a non-zero user id when it runs, and finally running it
as `exam-app` on 8093 against the database so `/health` answers.

Task 9 is there because a `USER` line in a file proves nothing. It runs the
image and asks it who it is, which catches the candidate who added the line
after they built.

Task 4 checks that the volume is older than the container, which is the
only evidence available that the container was really destroyed and
recreated. The task text says so, so nobody is being tricked.

## The size check reads what they read

`docker image inspect` reports the compressed size on Docker installations
that use the containerd image store, which is roughly a quarter of the
number `docker image ls` prints. A 738MB image would have passed a 400MB
limit. The check parses the size from `docker image ls`, which is the
number day 8 taught them to read.

## Clearing up afterwards

```
docker rm -f exam-web exam-db exam-app
docker network rm exam-net
docker volume rm examdata
docker image rm exam-notes:v1
```

## Verifying the paper itself

From the repository root, `tests/verify.sh` marks a clean laptop (expects
0/10), then does all ten tasks for real and marks again (expects 10/10).
The reference answer is `solutions/solve.sh`, and it is not in the image.
