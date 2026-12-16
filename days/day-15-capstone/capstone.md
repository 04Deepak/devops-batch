# Day 15 Capstone

No commands today. You have done all of this before, across fourteen days.
Today you do it without a handout telling you which key to press.

You have 75 minutes. Nobody is expected to need all of it, and nobody is
judged on finishing first.

---

## What you must produce

A fresh clone of **your own** repository, deployed into a **clean namespace**,
running and serving, with three requirements changed from what you have run
before.

### The requirements

1. **Your application listens on port 9090, not 8080.**
   Not just the environment variable: the Pod, its probes, and its Service
   must all agree, and the application must actually be serving on 9090 when
   you are done.

2. **An extra setting called `BATCH_NAME` reaches the application
   container**, carrying any value you like, delivered through the ConfigMap
   and not written into the Deployment.
   The application ignores this setting. That is deliberate: the task is to
   prove you can get a value from a ConfigMap into a running container, which
   is the shape of every real configuration change you will ever make.

3. **Three replicas of the application**, all Running and Ready, all serving
   the same data.

### What you must be able to show

- `kubectl -n YOURNAMESPACE get pods` listing three application Pods Ready,
  plus the database.
- A `curl` to `/health` returning `{"status":"ok"}`, reaching the application
  through its Service or Ingress, not through a Pod's address.
- A note you POST being readable afterwards, from any of the three replicas.
- The value of `BATCH_NAME` read from inside a running container.

---

## Rules

- **Start from a fresh clone**, in a new directory. Not the working copy you
  have been using all fortnight. `git clone` your own repository.
- **A clean namespace**, one you have not used before. Pick a name and use it
  everywhere.
- You may use **either** the raw manifests **or** the Helm chart. Both are in
  your repository and both can satisfy the requirements. Pick one and commit
  to it; switching halfway is how people run out of time.
- Your notes, your previous handouts, and the error sheets are all fair game.
  Reading your own notes is the skill.
- Ask the instructor only after you have run the three commands from day 4's
  card and `kubectl describe`. Bring what they said with you.

---

## How to think about the port

This is the part that will take the longest, and the reason it is here.

Changing the port is not one change. Ask yourself where a port number
appears in what you built, and you will find more than one answer. Find them
all before you apply anything.

`helm template`, or just reading your manifests, will show you every place a
port is written down. Looking is faster than guessing.

---

## When you are done

Put your hand up. The instructor will ask you to show the four things above,
and will ask you one question about something you changed.

Then commit your work on a branch and push it. Your repository at the end of
today is the thing you will show people.

---

## If you get stuck

In this order:

1. `kubectl -n YOURNAMESPACE get pods`. What is the STATUS, exactly?
2. If the Pod is not there at all: did you apply the namespace first?
3. If `ImagePullBackOff`: `describe` the Pod and read the image name it
   printed back to you.
4. If `CrashLoopBackOff`: `logs`, with `-c app` if needed.
5. If `CreateContainerConfigError`: `describe`, and read which key is
   missing.
6. If `Running` but `0/1`: the readiness probe is failing. `describe`, and
   look at the probe's port and path.
7. If the Pods are fine but nothing answers: `get endpoints`. Then compare
   the Service's `targetPort` with the container's port.
8. If `curl` cannot resolve the name: `/etc/hosts`, day 4.

That list is the whole course in eight lines. If one of them solves it, you
did not need the instructor.

---

## Stretch, if you finish early

1. Install or apply a **second** complete copy alongside the first, in the
   same namespace, under a different name, without breaking the first one.
   Work out what collides and what does not. There is one thing that will
   refuse outright, and the error message tells you exactly what it is.
2. Break it for your neighbour: change one character somewhere in their
   working copy, hand it back, and let them find it. Pick something that
   produces a plausible, misleading symptom. This is the single best way to
   discover whether you can really read a failure.
