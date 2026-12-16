# Day 6 Session: GitHub

**Student handout:** `lab.md` in this directory.

Two things have to land today or the back half of the course stalls: every
student has a working repository on GitHub, and every student has pulled
tomorrow's Docker images at home.

---

## Before the room arrives

- [ ] **The batch organisation exists on GitHub and every student is a
      member**, with permission to create repositories in it. Doing this
      live for fifteen people costs the session.
- [ ] Decide and write down the exact organisation name. Students type it
      into a remote URL; a typo is the most common failure of the day.
- [ ] Repositories are **public**. Actions minutes are unlimited on public
      repositories and capped on private ones, which matters on days 10 and
      11.
- [ ] **Walk the whole lab yourself on GitHub once, today.** The git
      mechanics here were verified against a local repository, but the
      GitHub web steps, the SSH key page, the pull request screens and the
      merge button, were not, and the interface moves. Click through it so
      the room's first attempt is not yours too.
- [ ] Have the Docker Desktop download links for macOS and Windows ready to
      paste. Apple Silicon and Intel are different downloads.

---

## 15 min: Recap

Homework was a branch, a merge, a deleted branch, and `git log --oneline`.
Ask one student to read their log aloud. You are listening for commit
messages that describe a change rather than saying "update".

Then today's frame in one line: yesterday git remembered your work; today
somebody else can see it.

---

## 45 min: Concept and live demo

Keep the concept short, because the lab has web clicking in it and that
always runs long.

**A remote is a nickname for a repository somewhere else.** That is the
whole idea. Demonstrate:

```bash
git remote add origin git@github.com:YOUR-ORG/notes-app.git
git remote -v
git push -u origin main
```

Say what `-u` does once: it records which remote branch your local branch
corresponds to, which is why every later `git push` needs no arguments.

Then the loop, which is the actual subject of the day. Draw it on the board
and leave it there:

```
branch  ->  commit  ->  push  ->  pull request  ->  review  ->  merge  ->  pull
```

Say plainly: this is how every company you join works, and nobody commits
straight to `main`. The rule is not bureaucracy; it is that `main` must
always work, because from day 10 a robot builds whatever is on it.

Demonstrate the whole loop live on your own repository, including opening a
pull request in the browser and looking at **Files changed**. Narrate the
Files changed tab specifically: it shows what changed, not the whole
project, and it is the only view a reviewer should use.

Finish with the key, which they already have from day 3:

```bash
ssh -T git@github.com
```

```
Hi yourusername! You've successfully authenticated, but GitHub does not provide shell access.
```

Read that out and say it is a success, because half the room will read
"does not provide shell access" as a failure.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 6. This lab has more waiting and clicking than any
other, so circulate harder, not less.

Pace markers:

- 20 min in, every student has their key on GitHub and `ssh -T` working.
- 40 min in, `main` pushed and visible in the browser.
- 60 min in, pull requests open and being reviewed in pairs.

Watch for:

- A typo in the organisation name. Costs five minutes each time; the reset
  block in the handout fixes it.
- Anyone who ticked "Add a README file". They will hit the rejected push.
  That is breakage 1; let them hit it, then do the clinic.
- Anyone about to paste their **private** key into the GitHub key box. Stop
  that immediately and check the whole room when you see one.
- Pairs who approve each other's pull requests in four seconds without
  opening Files changed. Make them say out loud what the change was.
- Students who merge and then wonder why their container does not have the
  change. They have not pulled. That is the loop's last arrow and it is the
  one people forget.

Fast third: the second pull request in the stretch task, reviewed by a
different person, plus the `git log -1 --format=...` question.

---

## 25 min: Breakage clinic

### Breakage 1: the push that is rejected

Reproduce it by pushing from one clone after another clone has pushed, which
is also the real-world version:

```bash
git push origin main
```

```
 ! [rejected]        main -> main (fetch first)
error: failed to push some refs to 'github.com:YOUR-ORG/notes-app.git'
hint: Updates were rejected because the remote contains work that you do not
hint: have locally. This is usually caused by another repository pushing to
hint: the same ref. If you want to integrate the remote changes, use
hint: 'git pull' before pushing again.
hint: See the 'Note about fast-forwards' in 'git push --help' for details.
```

Ask the room what git just told them to do. It is in the message. Then do
it, and let the next thing happen on its own:

```bash
git pull
```

```
Auto-merging README.md
CONFLICT (content): Merge conflict in README.md
Automatic merge failed; fix conflicts and then commit the result.
```

Yesterday's conflict, arriving from someone else's work rather than your own
branch. Resolve it on screen the same way, then push. This is the single
most valuable sequence of the week: rejected, pull, conflict, resolve, push.

Then the sentence about `--force`: it makes the error go away by deleting
the other person's commits. Say it is the fastest way to be remembered badly
on a team, and that the hint never suggests it.

### Breakage 2: Permission denied (publickey)

```bash
ssh -T git@github.com
```

```
git@github.com: Permission denied (publickey).
```

Three causes, checked in this order:

1. The key was never added to GitHub. Check the Settings page.
2. The wrong half was pasted. The one that goes to GitHub ends in `.pub`.
3. The private key's permissions are wrong, which they saw on day 3.

```bash
ls -l ~/.ssh
```

Connect it back: day 3's `WARNING: UNPROTECTED PRIVATE KEY FILE!` is the
same problem wearing a different message.

### Breakage 3: the empty pull request

Commit to `main` instead of a branch, then try to open a pull request from
it:

```bash
git switch main
echo "a change" >> README.md
git commit -am "a change on main"
git push
```

Then go to GitHub and try to open a pull request. There is nothing to
compare: the branch you would merge from and the branch you would merge into
are the same one. GitHub says there is nothing to compare.

The lesson is the convention in Part 6 of the handout, and it is worth
repeating out loud: one branch per change, every change through a pull
request, `main` always works. From day 10 a robot enforces the last one.

---

## 20 min: Homework brief, and the one that matters

Homework has four items, and item 3 is the one you should spend this slot
on.

**Make them pull the Docker images tonight.** Put the three commands on
screen and have the room photograph them:

```bash
docker pull python:3.12-slim
docker pull postgres:16
docker pull nginx:alpine
```

Say the cost plainly: fifteen people pulling these over one wifi connection
tomorrow takes most of an hour, and it is an hour taken from everyone in the
room, not only from whoever skipped it.

Give out the Docker Desktop links now, and tell anyone whose laptop cannot
install it to say so tonight rather than at 9am tomorrow.

Point forward: tomorrow nothing happens on the server. Everything happens on
their own machine, for the first time since day 1.
