# Day 11 Session: Building and publishing

**Student handout:** `lab.md` in this directory.

Everything today exists to make tomorrow possible. The one thing every
student must leave with is **their own image's commit-hash tag, written
down**. A student without it cannot do day 12's lab.

---

## Before the room arrives

- [ ] **Check the clock on the whole course.** This is the day the design
      names as the decision point: if the batch is behind, day 3's unit-file
      section and day 9's volume deep-dive are the two blocks to drop, not
      anything from day 12 onward.
- [ ] Both workflows pass `actionlint`, and the CI commands were run for
      real. **The push to GHCR itself was not verified**, because it
      publishes to a real account. Run this workflow on one of your own
      repositories before class and confirm the package appears with two
      tags.
- [ ] **Check the room's usernames for capital letters before this session.**
      Run `build.yml` on a real repository once and it will tell you: an
      account like `04Deepak` or `Deepak-root` makes
      `ghcr.io/${{ github.repository }}` an invalid tag, and the build dies
      before it starts with a message that never says "username". The lab's
      "Work out the image name" step exists because of that, found by
      running it for real rather than by reading it. Anyone whose name is
      all lowercase will not see the problem and will wonder why the step is
      there, which is the point to make out loud.
- [ ] Decide whether packages are published under the organisation or the
      student's own account, and make sure `$GITHUB_REPOSITORY`
      resolves the way you told them on day 8.
- [ ] Have a way to collect the commit hashes: a shared document, or a note
      on the board per student. Someone will lose theirs overnight.

---

## 15 min: Recap

Homework was a second deliberate break and the CI run time. Ask for two
numbers from the room, then say they will compare them again in an hour.

Frame today against day 8: they built an image and pushed it with a token
they created by hand. Ask what happens when there are five people and twenty
commits a day. Today is the answer.

---

## 45 min: Concept and live demo

Three ideas, in this order.

**One: why two workflows.** Tests run on every branch and every pull request.
Publishing happens only on `main`. Say why plainly: a pull request is
somebody else's code until it is merged, and you do not publish somebody
else's code. Show the `on:` blocks of both files side by side.

**Two: the token nobody made.** Point at
`password: ${{ secrets.GITHUB_TOKEN }}` and ask who created it. Nobody.
GitHub mints one per run and discards it afterwards. It cannot be copied out
and reused, and it expires on its own, which makes it better than the token
they made on day 8.

Then the catch, which is the clinic's first breakage: by default that token
can only read. Show the `permissions:` block and say that leaving it out
produces a denial that reads like a login problem but is not one.

Then show the Settings page for repository secrets, and answer day 9's open
question out loud: `.env` is for your laptop, repository secrets are the same
idea for a machine, and neither of them is ever in git.

**Three: two tags, one image.** This is the part that earns tomorrow. Build
and tag twice on the projector:

```bash
docker image ls | grep notes-app
```

```
ghcr.io/example/notes-app:a025a49cc01315ab...  4e11b4e05b0d
ghcr.io/example/notes-app:latest               4e11b4e05b0d
```

Same image id, two names. Then change a line, rebuild `latest`, and list
again:

```
ghcr.io/example/notes-app:latest               e1a743c662cb
ghcr.io/example/notes-app:a025a49cc01315ab...  4e11b4e05b0d
```

`latest` moved. The hash did not. Ask the room what `latest` tells you about
what is running in production. Nothing, is the answer. That is why tomorrow's
manifests name the hash.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 6.

Pace markers:

- 20 min in, the workflow written and pushed on a branch, with only CI
  running on it.
- 40 min in, merged, and the build workflow running on `main`.
- 55 min in, the package visible with two tags, and set to public.
- Remainder on Part 4, the tag experiment, which is the part to protect.

Watch for:

- Students waiting on a queued build and assuming failure. Builds take longer
  than yesterday's tests; that is the comparison their homework asked for.
- Anyone who leaves the package private. Check this student by student; it
  is tomorrow's most likely blocker.
- A student who pushes the branch and waits for the build workflow that will
  never run on it. That is correct behaviour, and worth asking them to
  explain.
- **Everybody writing their hash down.** Walk the room and check. This is
  the only piece of homework in 15 days that blocks the next session
  outright.

Fast third: the image-size gate in the stretch task, and the argument about
whether a big image should fail the build or warn.

---

## 25 min: Breakage clinic

### Breakage 1: denied, but not a login problem

Delete the `permissions:` block and push to `main`:

```
denied: installation not allowed to Create organization package
```

Ask the room what they would check first. Most will say the login step, and
the login step is fine; it succeeded earlier in the log. The token logged in
correctly and then was not allowed to write.

Teach the general shape: **authentication and authorisation are different
failures that look alike.** "Who are you" succeeded; "may you do this" did
not. Put `permissions:` back and it publishes.

### Breakage 1a: the capital letter in a username

Worth two minutes even if nobody hits it, because it is a clean example of a
message that tells you the truth and still tells you nothing.

Delete the "Work out the image name" step on a repository whose owner has a
capital letter, push to `main`, and show them the log:

```
ERROR: failed to build: invalid tag "ghcr.io/04Deepak/notes-app:a025a49cc013...": repository name must be lowercase
```

Ask the room what is wrong before explaining. They will look for a typo in
the tag, because the message is about tags. Then point at the one capital
letter. Three things to draw out:

- The rule belongs to registries, not to GitHub. The same name is a perfectly
  good account and a perfectly bad image name, which is why one step has to
  translate between them.
- It failed before the build, so nothing in the log is about their code. Ten
  minutes can go into reading a Dockerfile that was never read by anything.
- Half the room will never meet this bug on their own machine. That is what
  makes it worth showing: it is the shape of nearly every bug you will debug
  for someone else.

### Breakage 2: the secret that is empty

Show the Settings page, add a secret, and reference it from a pull request
opened from a fork. It arrives empty.

Explain why before anyone calls it a bug: if secrets were available to pull
requests from forks, anyone could open a pull request whose workflow prints
your secrets to a public log. The emptiness is a deliberate defence.

Then the practical rule: anything that needs a secret runs on `main`, after
review, not on an incoming pull request.

### Breakage 3: deployed the wrong thing

The most valuable five minutes of the day.

```bash
docker pull ghcr.io/YOUR-ORG/notes-app:latest
docker image ls | grep notes-app
```

Note the id. Push a change, wait for the build, pull `latest` again, and list
again. The id has changed under the same name.

Now ask the questions that matter, and let them sit:

- If production is running `latest`, which commit is running right now?
- If this release is broken, what do you roll back **to**?
- If two machines pulled `latest` an hour apart, are they running the same
  thing?

Nobody can answer the first, the second has no name to point at, and the
third is no. Then show the hash tag, which answers all three.

Say the rule for the rest of the course: **`latest` is a convenience for
humans on their own laptop, and a liability everywhere else.** Tomorrow's
manifests name the hash, and that is why their homework was to write it down.

---

## 20 min: Homework brief and questions

Four items, and item 2 is the one that blocks tomorrow: the full commit-hash
tag of their most recent build, written somewhere safe. Say explicitly that a
student who arrives without it cannot start day 12's lab, and have them show
you they have it before they leave if you can.

Point forward: tomorrow nothing new gets built. Everything they have made in
eleven days, the application, the image, the registry, the pipeline, finally
runs somewhere that can keep it running without them.
