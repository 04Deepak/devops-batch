# Days 7 and 8 practical: Docker

Ten tasks on running containers and building an image worth publishing.
Pass mark 7.

This paper poses nothing inside itself. The student works in their own
terminal, with their own `docker` commands, in their own `notes-app` clone.
The container only looks at what they left behind: the running containers,
the named volume, the Dockerfile on disk, and the image they built.

## Sitting it

From inside the `notes-app` clone:

```
cd ~/notes-app
~/devops-batch/tests/exam.sh docker
```

Read the ten tasks, do them in that same terminal the ordinary way, then:

```
~/devops-batch/tests/exam.sh docker check
```

Run `check` as often as you like. If the script is started from somewhere
else it asks where the clone is.

## What it mounts, and why

| Mount or flag | Why |
|---|---|
| `-v /var/run/docker.sock:...` | so it can see the containers, volumes and images you made |
| `-v "$PWD":/work` | so it can read the Dockerfile and .dockerignore you wrote |
| `--add-host=host.docker.internal:host-gateway` | so it can reach the ports you published |

Mounting the Docker socket gives this container control of your Docker. It
is your own laptop and the image is forty lines of shell you can read, but
it is worth saying out loud rather than having somebody notice it later.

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

## The size check reads what you read

`docker image inspect` reports the compressed size on Docker installations
that use the containerd image store, which is roughly a quarter of the
number `docker image ls` prints. A 738MB image would have passed a 400MB
limit. The check parses the size from `docker image ls`, which is the
number day 8 taught you to read.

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
