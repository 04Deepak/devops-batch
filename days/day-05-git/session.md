# Day 5 Session: Git

**Student handout:** `lab.md` in this directory.

Today is the first day the room touches the application they will deploy on
day 15. Treat that as an event; say what it is and that they will not be
writing any of it.

---

## Before the room arrives

- [ ] **A clean copy of the app at `/opt/notes-app` on every container,
      world-readable.** The lab opens with `cp -r /opt/notes-app ~/notes-app`.
- [ ] **That copy contains exactly six files, and no more.** The canonical
      copy is `https://github.com/04Deepak/notes-app`, which holds those six
      and nothing else, so seeding the server is one command:

      ```bash
      git clone https://github.com/04Deepak/notes-app /opt/notes-app
      rm -rf /opt/notes-app/.git
      chmod -R a+rX /opt/notes-app
      ```

      The `rm -rf` matters. Part 1 has them run `git init` on this
      directory, and `git init` inside a clone prints
      `Reinitialized existing Git repository` and leaves someone else's
      history and remote in place. Delete the `.git` and they start the
      history themselves, which is the lesson.

      The six files, if you ever need to check by hand:

      ```
      README.md  app.py  requirements.txt  requirements-dev.txt  test_app.py  .gitignore
      ```

      `app/` also holds `Dockerfile`, `.dockerignore`, `compose.yaml` and
      `.env.example`. Those are the answer key. Day 8 is the students
      writing the first two and day 9 is them writing the other two, so a
      seed copied straight from `app/` hands them every lesson of both days
      before they start. This is the easiest mistake to make here and the
      most expensive: you lose two of the fifteen days and do not find out
      until the room says "it is already there."
- [ ] **That copy must not contain `__pycache__` or `.pytest_cache`.**
      Verified: if it does, `ls` and `git status` in Part 1 show directories
      the handout does not, and on day 1 you learned what a mismatched
      listing does to a beginner's confidence. Copy it with
      `rsync -a --exclude __pycache__ --exclude .pytest_cache` or from a
      fresh clone.
- [ ] The copy keeps its `.gitignore`. Part 7 depends on `.env` already
      being ignored, and the handout shows that file's contents.
- [ ] `git` is installed. Verified absent from a plain Ubuntu base.
- [ ] Decide what email the batch uses. If they already have GitHub
      accounts, it must be that address, because tomorrow's commits need to
      match.

---

## 15 min: Recap

Homework was the server reached three ways, then stopped, then bound to
loopback only. Ask for the answer to question 4 out loud. The answer you
want: card question 3, the address it is listening on.

Hold the card up. Say they will not need it today and will need it on day 9.

---

## 45 min: Concept and live demo

Open with the problem, not the tool. Ask: what do you do today when you
want to change a file but might want the old version back? The honest
answers are `file-final-v2-REAL.txt` and a folder called `backup`. Git is
what that becomes when it is done properly.

The model, in four sentences, written on the board:

- A **commit** is a saved state of the whole project, with a name and a
  message.
- A **branch** is a line of commits you can work on without disturbing
  another.
- **Merging** brings one line of work into another.
- A **conflict** is git refusing to guess when two lines of work changed the
  same thing.

Then type, narrating:

```bash
git config --global user.name "Deepak"
git config --global user.email "deepak@example.com"
git init
git status
git add .
git commit -m "Add the notes application"
git status
```

Read `git status` out loud as English every single time. Say the thing they
need for the next ten days: **git's messages tell you the next command, and
almost nobody reads them.** Point at the `(use "git add <file>..." ...)`
lines as proof.

Then show the history and one change:

```bash
git log --oneline
git diff
```

Do not teach the staging area as a concept. Let them discover it as "the
in-between place" from `git status`, which is how the handout frames it.

---

## 75 min: Student lab

`lab.md`, Part 0 to Part 7.

Pace markers:

- 15 min in, everyone has a repository with one commit.
- 35 min in, through Part 4, branches.
- 55 min in, into Part 6, the conflict. **Nobody should leave today without
  having resolved a conflict with their own hands.** If the room is behind,
  cut Part 7's undo section, not Part 6.

Watch for:

- Anyone who skipped Part 0 and hit the identity error. It is the most
  common failure of the day and it is harmless.
- Students who resolve a conflict by deleting the whole file.
- Students stuck in nano with conflict markers. Same nano problem as day 1.
- Anyone running `git commit` with no `-m` and landing in an editor they
  did not ask for. Tell them `:wq` if it is vim, or press Ctrl+X if it is
  nano, and then use `-m` next time.

Fast third: the `git log -S` stretch task, then make them explain in one
sentence what it searched.

---

## 25 min: Breakage clinic

### Breakage 1: a conflict, slowly

The lab already made them do one. Do it again on the projector anyway, and
this time read the markers out loud character by character.

```
<<<<<<< HEAD
This line came from main.
=======
This line came from the branch.
>>>>>>> change-the-end
```

Say: everything above `=======` is what you have, everything below is what
you are bringing in, and the name after `>>>>>>>` is where it came from.
Then resolve it by editing, `git add`, `git commit`. Say plainly that there
is no magic command, and that a conflict is not a mistake; it is a question.

Also show the escape hatch, because a stuck student will need it tomorrow:

```bash
git merge --abort
```

### Breakage 2: the secret that does not go away

This is the most important five minutes of the day.

```bash
echo "DATABASE_URL=postgresql://notes:supersecret@localhost/notes" > .env
git add .env
git commit -m "oops, committed the env file"
```

Now "fix" it the way everyone first tries:

```bash
echo ".env" >> .gitignore
git rm --cached .env
git commit -m "stop tracking .env"
git ls-files
```

The file is no longer tracked. The room will believe it is fixed. Then:

```bash
git log --oneline -- .env
```

```
7409af8 stop tracking .env
9df7480 oops, committed the env file
```

```bash
git show HEAD~1:.env
```

```
DATABASE_URL=postgresql://notes:supersecret@localhost/notes
```

Let that sit on the projector. The password is still there, readable by
anyone who clones the repository, and it will be there forever.

The rule: a secret that has been committed is a secret that has been
leaked. The fix is to change the password, not to edit git. Tomorrow their
repositories become public on GitHub, which is exactly when this stops being
theoretical.

### Breakage 3: detached HEAD

```bash
git checkout <the first commit id>
```

```
Note: switching to '7ef0b0c'.

You are in 'detached HEAD' state. You can look around, make experimental
changes and commit them, and you can discard any commits you make in this
state without impacting any branches by switching back to a branch.
```

```bash
git status
```

```
HEAD detached at 7ef0b0c
```

This is the state that makes people think they have destroyed the
repository. Nothing is lost and nothing is broken; they are standing on a
commit instead of on a branch. Point out that git explained the whole thing
and offered the fix in its own message, which nobody read.

```bash
git switch main
```

```
Previous HEAD position was 7ef0b0c first
Switched to branch 'main'
```

Close the clinic with the sentence that covers all three: **git tells you
what state you are in and what to type next. Read the message.**

---

## 20 min: Homework brief and questions

Homework is a branch, a file, a merge, and a deleted branch, ending in
`git log --oneline`. It is deliberately the same shape as today's Part 4 and
5, because tomorrow the same shape becomes a pull request.

Point forward: tomorrow this repository leaves their container and goes to
GitHub, they will use the SSH key they made on day 3, and somebody else in
the room will review their work.
