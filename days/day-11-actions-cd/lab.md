# Day 11 Lab: The robot builds and publishes

On day 8 you built an image and pushed it by hand, with a token you had to
create. Today that stops being your job.

```bash
cd ~/notes-app
git switch main
git pull
git switch -c add-build
```

---

## Part 1: A second workflow

Yesterday's `ci.yml` tests. This one builds and publishes, and only for
`main`.

```bash
nano .github/workflows/build.yml
```

```yaml
name: Build and publish

on:
  push:
    branches:
      - main

jobs:
  build:
    name: Build and push the image
    runs-on: ubuntu-latest

    permissions:
      contents: read
      packages: write

    steps:
      - name: Get the code
        uses: actions/checkout@v4

      - name: Log in to the registry
        uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Work out the image name
        run: |
          echo "IMAGE=ghcr.io/$(echo "$GITHUB_REPOSITORY" | tr '[:upper:]' '[:lower:]')" >> "$GITHUB_ENV"

      - name: Build and push
        uses: docker/build-push-action@v6
        with:
          context: .
          push: true
          tags: |
            ${{ env.IMAGE }}:${{ github.sha }}
            ${{ env.IMAGE }}:latest
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

Two workflows, not one, and the split is deliberate: tests run on every
branch and every pull request, publishing happens only when something reaches
`main`. A pull request is somebody else's code until it is merged, and you do
not publish somebody else's code.

### The step in the middle

`$GITHUB_REPOSITORY` is set for you on every run and holds `owner/name`, so
the obvious thing to write is `ghcr.io/${{ github.repository }}` and never
think about it again. It works, right up until your username has a capital
letter in it, and then it fails on your first merge to `main` with a message
about tags that does not mention usernames at all. Day 8 part 6 taught you
the rule: registries refuse capitals.

So the step lowercases it once and writes the answer into `$GITHUB_ENV`,
which is how one step hands a value to the steps after it. `${{ env.IMAGE }}`
below is that value. `tr` is day 1's.

If your GitHub username is all lowercase already, this step changes nothing
and costs you a second. Leave it in: you will work with other people's
accounts, and this is the kind of bug that only appears on somebody else's
machine.

---

## Part 2: The token you do not have to make

On day 8 you created a personal access token by hand. Look at the login step
again:

```yaml
          password: ${{ secrets.GITHUB_TOKEN }}
```

You never created that. GitHub makes a fresh token for every run and throws
it away afterwards. It belongs to the run, not to you, which is why it is
better than your token: it cannot be copied out and reused, and it expires on
its own.

By default it can only read. Publishing a package needs this, which is why it
is in the file:

```yaml
    permissions:
      contents: read
      packages: write
```

Leave that block out and the push is denied. You will see exactly that in the
clinic.

### Secrets you do have to make

`GITHUB_TOKEN` is given to you. Anything else is not. To see where they live:
your repository, **Settings**, **Secrets and variables**, **Actions**. That
is where a database password or an API key for a real deployment would go,
and it is the answer to the question day 9 left open: your `.env` is for your
laptop, and this is the same thing for a machine.

A secret set there is write-only. You can replace it; you cannot read it
back, not even as the person who set it.

---

## Part 3: Push it and watch

```bash
git add .github/workflows/build.yml
git commit -m "Build and publish the image on every push to main"
git push -u origin add-build
```

Open the pull request. Notice which workflow runs: **CI only**. The build
workflow does not run, because the branch is not `main`. That is `on:` doing
its job.

Get it reviewed, merge it, and now watch the Actions tab. Merging is a push
to `main`, so this time both workflows run.

Click into **Build and publish** and watch the build steps. Compare the total
time with yesterday's number from your homework.

When it finishes, go to your organisation's or your account's **Packages**.
`notes-app` is there, with two tags.

---

## Part 4: Two tags, one image

Look at the tags on the package. One is `latest` and one is a forty-character
commit hash.

They are two names for the same thing. On your laptop:

```bash
docker pull ghcr.io/YOUR-ORG/notes-app:latest
docker image ls | grep notes-app
```

Both names, one image id. Tagging is naming, not copying, which is why
pushing the second tag took no time.

Now the difference that matters. Change something and let the robot build
again:

```bash
git switch main
echo "" >> README.md
echo "A line to force a new build." >> README.md
git commit -am "Force a new build"
git push
```

When the run finishes:

```bash
docker pull ghcr.io/YOUR-ORG/notes-app:latest
docker image ls | grep notes-app
```

```
ghcr.io/YOUR-ORG/notes-app   latest                 e1a743c662cb
ghcr.io/YOUR-ORG/notes-app   a025a49cc01315ab...    4e11b4e05b0d
```

`latest` moved to a new image. The commit-hash tag did not and never will:
it names one exact build of one exact commit, forever.

That is why tomorrow's cluster will refer to the hash and not to `latest`. A
deployment that says `latest` cannot tell you what is running, and cannot be
rolled back to what was running before, because the name has moved.

---

## Part 5: The cache

Look at the build log's first run against its second. The second was faster,
and the layer steps say they came from cache.

```yaml
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

`gha` is GitHub Actions' own cache. Without those two lines, every run starts
from nothing: it has never seen your `requirements.txt` before, so it
installs everything from scratch, every time. With them, day 8's layer
ordering starts paying off on a machine you do not own.

This is the third time layer order has mattered. It will not be the last.

---

## Part 6: Make the package public

If you did not already do this on day 8: open the package, **Package
settings**, **Change visibility**, **Public**.

Tomorrow Kubernetes pulls this image. A private package needs credentials
configured in the cluster, and getting that wrong produces
`ImagePullBackOff`, which is the most common first failure in a cluster
anywhere. Make it public now and skip that tomorrow.

---

## Stretch task

Add a job that refuses to publish an image that is too big.

1. Add a step after the build that runs
   `docker image inspect ghcr.io/YOUR-ORG/notes-app:latest --format='{{.Size}}'`,
   with your username in lowercase.
2. Make the step fail if the number is larger than, say, 300000000 bytes.
3. Push something that breaks it, and watch the publish stop.

Then answer: is failing the build the right response to a large image, or
should it be a warning? There is no single correct answer, and the argument
is the point.

---

## Catch-up block

Missed today? This leaves you where day 12 starts: an image published by the
robot, tagged with a commit hash, and public.

```bash
cd ~/notes-app
git switch main
git pull
mkdir -p .github/workflows
```

Type the workflow from Part 1 into `.github/workflows/build.yml`, then:

```bash
git add .github/workflows/build.yml
git commit -m "Build and publish the image on every push to main"
git push
```

Watch the Actions tab until **Build and publish** is green, then check your
Packages page for two tags, and set the package to public. Write down the
commit-hash tag; you need it tomorrow.

---

## Reset block

The workflow is a file, so there is nothing to clean up but the file.

```bash
cd ~/notes-app
git switch main
git pull
cat .github/workflows/build.yml
```

If a published image is wrong, do not delete it. Push a fix and let the robot
publish a new one; the old hash tag stays, which is exactly what you want when
you need to go back to it.

If you are stuck, read the **first** red step of the failed run, not the last.

---

## If you see this error, do this

```
denied: installation not allowed to Create organization package
```
The `permissions:` block is missing, or `packages: write` is not in it. The
token can read by default and nothing else.

```
unauthorized: unauthenticated: User cannot be authenticated with the token provided.
```
The login step is wrong. Check `registry: ghcr.io` and that the password is
`${{ secrets.GITHUB_TOKEN }}`, not a token you typed in.

```
buildx failed with: ERROR: failed to solve: failed to read dockerfile
```
`context: .` is looking in the repository root and your `Dockerfile` is not
there, or is named something else. Day 8's error, on somebody else's machine.

**The build workflow did not run when I pushed my branch.**
Correct. It only runs on `main`. Open a pull request and merge it.

**The secret I set is empty in the run.**
A secret is not available to a workflow triggered by a pull request from a
fork. That is deliberate: otherwise anyone could open a pull request that
prints your secrets. Secrets are available on `main`.

```
Error: buildx failed with: ERROR: denied: permission_denied: write_package
```
You are logged in but not allowed to publish under that name. Check that
`$GITHUB_REPOSITORY` names an account or organisation you can publish to.

```
ERROR: failed to build: invalid tag "ghcr.io/04Deepak/notes-app:a025a49cc013...": repository name must be lowercase
```
You left the "Work out the image name" step out, or you went back to
`ghcr.io/${{ github.repository }}` in the tags. Your username has a capital
letter in it and registries do not take them. This failure happens before
anything is built, so there is nothing in the log about your code: the whole
message is the last four words.

---

## Homework

1. Confirm your Packages page shows `notes-app` with both a `latest` tag and
   a commit-hash tag, and that it is public.
2. Write down the full commit-hash tag of the most recent build. **You need
   this tomorrow**; put it somewhere you will not lose it.
3. Compare the build workflow's run time to yesterday's CI number, and write
   both down.
4. Push one more commit to `main` and confirm a new hash tag appears while
   the old one stays.
5. Bring the commit hash from question 2 to the next session.

Question 2 is not busywork. Tomorrow you write a file that names that exact
image, and a student without their hash cannot do the lab.
