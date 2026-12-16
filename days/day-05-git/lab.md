# Day 5 Lab: Git

Today you stop being afraid of losing work. Git remembers every version of
every file you tell it about, and lets you go back to any of them.

You also meet the application you will spend the next ten days deploying.
You are not going to write it or change how it works. You are going to put
it under version control, which is where everything else starts.

---

## Part 0: Tell git who you are

Git records who made each change. It refuses to work until you say.

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

Use the same email you will use for GitHub tomorrow. Check it took:

```bash
git config --global --list
```

```
user.name=Your Name
user.email=you@example.com
```

Skip this and your first commit fails with a long message about identity.
That is the most common day-5 error in the world.

---

## Part 1: A repository

Get your own copy of the application:

```bash
cp -r /opt/notes-app ~/notes-app
cd ~/notes-app
ls
```

```
README.md  app.py  requirements-dev.txt  requirements.txt  test_app.py
```

You may also see a `.gitignore`. Look at it now, because it matters in
Part 7:

```bash
cat .gitignore
```

```
__pycache__/
*.pyc
.pytest_cache/
.env
```

Have a look at what you are about to spend two weeks deploying:

```bash
cat README.md
```

Read it. It is short on purpose. Then make this directory a repository:

```bash
git init
```

```
hint: Using 'master' as the name for the initial branch. This default branch name
hint: is subject to change. To configure the initial branch name to use in all
hint: of your new repositories, which will suppress this warning, call:
hint:
hint: 	git config --global init.defaultBranch <name>
hint:
hint: Names commonly chosen instead of 'master' are 'main', 'trunk' and
hint: 'development'. The just-created branch can be renamed via this command:
hint:
hint: 	git branch -m <name>
Initialized empty Git repository in /home/student01/notes-app/.git/
```

The hint is noise. The last line is the point. Take the hint's advice
anyway, because GitHub calls it `main` and tomorrow is GitHub:

```bash
git branch -m main
```

Nothing is printed. Nothing printed is good news.

---

## Part 2: status, add, commit

The single most useful command in git:

```bash
git status
```

```
On branch main

No commits yet

Untracked files:
  (use "git add <file>..." to include in what will be committed)
	.gitignore
	README.md
	app.py
	requirements-dev.txt
	requirements.txt
	test_app.py

nothing added to commit but untracked files present (use "git add" to track)
```

Read it as a sentence, not as output. It says: you are on `main`, you have
never committed, and git can see five files it is not tracking. It also
tells you the next command. Git's error and status messages almost always
tell you the next command; most people never read them.

Tell git to track them:

```bash
git add .
git status
```

```
On branch main

No commits yet

Changes to be committed:
  (use "git rm --cached <file>..." to unstage)
	new file:   .gitignore
	new file:   README.md
	new file:   app.py
	new file:   requirements-dev.txt
	new file:   requirements.txt
	new file:   test_app.py
```

They moved from "untracked" to "to be committed". That in-between place is
called the staging area, and it exists so you can commit some changes and
not others.

Now save that state forever:

```bash
git commit -m "Add the notes application"
```

```
[main (root-commit) 9e3f1a2] Add the notes application
 6 files changed, 230 insertions(+)
 create mode 100644 .gitignore
 create mode 100644 README.md
 create mode 100644 app.py
 create mode 100644 requirements-dev.txt
 create mode 100644 requirements.txt
 create mode 100644 test_app.py
```

Your `9e3f1a2` will be different; it is the name of this commit, and the
insertion count depends on the exact files you were given. Check:

```bash
git status
```

```
On branch main
nothing to commit, working tree clean
```

"Clean" means every change is saved. This is the state you want to be in
before you try anything risky.

---

## Part 3: Seeing what changed

Change something harmless:

```bash
echo "" >> README.md
echo "Deployed by me during the DevOps batch." >> README.md
git status
```

```
On branch main
Changes not staged for commit:
  (use "git add <file>..." to update what will be committed)
  (use "git restore <file>..." to discard changes in working directory)
	modified:   README.md

no changes added to commit (use "git add" to track files)
```

See exactly what you changed:

```bash
git diff
```

```diff
diff --git a/README.md b/README.md
index 3f1c8a9..7b2e4d1 100644
--- a/README.md
+++ b/README.md
@@ -93,3 +93,5 @@ The split between the two requirements files matters: the image you ship on
 day 8 installs only the first one, because a test runner has no business in
 production.
+
+Deployed by me during the DevOps batch.
```

Lines starting with `+` are added, `-` are removed. The `@@` numbers are
line positions and will not match the example. Commit it:

```bash
git add README.md
git commit -m "Add a line about the batch"
```

Look at your history:

```bash
git log --oneline
```

```
4c7d8e1 (HEAD -> main) Add a line about the batch
9e3f1a2 Add the notes application
```

Two commits, newest first. `HEAD -> main` means "you are here". If you pipe
this into another command the decoration disappears, which is why you will
sometimes see it and sometimes not.

---

## Part 4: Branches

A branch is a separate line of work. Make one:

```bash
git switch -c add-greeting
```

```
Switched to a new branch 'add-greeting'
```

`-c` means create. Change the README on this branch:

```bash
echo "Greetings from the add-greeting branch." >> README.md
git add README.md
git commit -m "Add a greeting line"
```

Now go back and look:

```bash
git switch main
tail -2 README.md
```

```

Deployed by me during the DevOps batch.
```

Your greeting line is gone. It is not lost; it is on the other branch. This
is the thing to understand today: switching branches changes the files on
disk.

```bash
git switch add-greeting
tail -1 README.md
```

```
Greetings from the add-greeting branch.
```

There it is again.

---

## Part 5: Merging

Bring the branch's work into `main`:

```bash
git switch main
git merge add-greeting
```

```
Updating 4c7d8e1..b91a3f5
Fast-forward
 README.md | 1 +
 1 file changed, 1 insertion(+)
```

"Fast-forward" means `main` had not moved, so git just moved the pointer
along. No conflict is possible when that is true.

```bash
git log --oneline
```

```
b91a3f5 (HEAD -> main, add-greeting) Add a greeting line
4c7d8e1 Add a line about the batch
9e3f1a2 Add the notes application
```

Delete the branch; its work is in `main` now:

```bash
git branch -d add-greeting
```

```
Deleted branch add-greeting (was b91a3f5).
```

---

## Part 6: A conflict, on purpose

Conflicts are not an error. They are git saying "two people changed the
same line and I will not guess".

Make a branch and change the last line of the README:

```bash
git switch -c change-the-end
sed -i '$ d' README.md
echo "This line came from the branch." >> README.md
git commit -am "Change the last line on the branch"
```

`-am` is `add` and `commit` together, for files git already tracks.

Now go back to `main` and change the same line differently:

```bash
git switch main
sed -i '$ d' README.md
echo "This line came from main." >> README.md
git commit -am "Change the last line on main"
```

Now merge, and watch it refuse:

```bash
git merge change-the-end
```

```
Auto-merging README.md
CONFLICT (content): Merge conflict in README.md
Automatic merge failed; fix conflicts and then commit the result.
```

```bash
git status
```

```
On branch main
You have unmerged paths.
  (fix conflicts and run "git commit")
  (use "git merge --abort" to abort the merge)

Unmerged paths:
  (use "git add <file>..." to mark resolution)
	both modified:   README.md

no changes added to commit (use "git add" and/or "git commit -a")
```

Look at the file:

```bash
tail -5 README.md
```

```
<<<<<<< HEAD
This line came from main.
=======
This line came from the branch.
>>>>>>> change-the-end
```

Read the markers. Everything between `<<<<<<<` and `=======` is what you
had. Everything between `=======` and `>>>>>>>` is what you are merging in.
The words after `>>>>>>>` tell you where it came from.

Fix it by hand. Open it, delete the three marker lines and whichever
version you do not want, leaving only real text:

```bash
nano README.md
```

Leave just one line, for example `This line came from main.` Then:

```bash
git add README.md
git commit -m "Resolve the conflict, keeping main's line"
git log --oneline | head -3
```

A conflict is resolved when the markers are gone and you have committed.
There is no other step and no magic command.

---

## Part 7: Undoing things

Three different undos. Know which one you want before you type.

**Throw away a change you have not committed:**

```bash
echo "a mistake" >> README.md
git status
git restore README.md
tail -1 README.md
```

The mistake is gone, with no trace. `git restore` discards work
permanently; that is its job.

**Undo a commit, keeping the history honest:**

```bash
echo "something to revert" >> README.md
git commit -am "A commit I will undo"
git revert --no-edit HEAD
```

```
[main 2f8c1b4] Revert "A commit I will undo"
 Date: Wed Dec 16 04:43:13 2026 +0000
 1 file changed, 1 deletion(-)
```

```bash
git log --oneline | head -3
```

Both commits are there: the change and its undoing. `revert` adds a new
commit that reverses an old one. Nothing is rewritten, which is why it is
the safe one.

**Keep a file out of git entirely:**

Someone already thought about this. Make the file the existing
`.gitignore` is protecting you from:

```bash
echo "DATABASE_URL=postgresql://notes:supersecret@localhost/notes" > .env
git status
```

```
On branch main
nothing to commit, working tree clean
```

A file full of passwords is sitting in the directory and git does not even
mention it, because `.env` is listed in `.gitignore`. That is the whole
mechanism.

Now make a file nobody thought of:

```bash
echo "lots of boring output" > app.log
git status
```

```
On branch main
Untracked files:
  (use "git add <file>..." to include in what will be committed)
	app.log

nothing added to commit but untracked files present (use "git add" to track)
```

Git wants to track it. Add a pattern so it stops:

```bash
echo "*.log" >> .gitignore
git status
```

`app.log` is gone from the list, and `.gitignore` is modified instead.
Commit the rule:

```bash
git commit -am "Ignore log files"
```

Passwords, keys, `.env` files and logs do not go in git. On day 11 you will
put a real secret somewhere else on purpose.

A warning worth more than the rest of this part: `.gitignore` only stops
files git is **not already tracking**. If you commit a password and then add
it to `.gitignore`, the password is still in the history, forever, for
anyone who clones it. Ignoring it afterwards changes nothing.

---

## Stretch task

Find the commit that introduced a particular line, without scrolling
through the log.

```bash
git log -S "Greetings from the add-greeting branch" --oneline
```

Then explain, in one sentence, what that is doing differently from
`git log --oneline`. Then try:

```bash
git show <the commit id it gave you>
```

---

## Catch-up block

Missed today? This gets you to the state day 6 starts from: a repository
with history, on `main`.

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
cp -r /opt/notes-app ~/notes-app
cd ~/notes-app
git init
git branch -m main
git add .
git commit -m "Add the notes application"
echo ".env" > .gitignore
git add .gitignore
git commit -m "Ignore the .env file"
git log --oneline
```

You should see two commits. Then work Part 2 to Part 7 above by hand,
especially Part 6, because tomorrow you will do it with someone else's
changes.

---

## Reset block

Repository in a state you cannot explain? You have not lost anything that
is committed.

Mid-merge and want out:

```bash
cd ~/notes-app
git merge --abort
git status
```

```
On branch main
nothing to commit, working tree clean
```

Working tree a mess and nothing worth keeping:

```bash
git restore .
git status
```

Completely lost? Delete the copy and start again. Nothing in it is unique
to you:

```bash
cd ~
rm -rf ~/notes-app
cp -r /opt/notes-app ~/notes-app
```

Then run the catch-up block.

---

## If you see this error, do this

```
Author identity unknown

*** Please tell me who you are.
```
You skipped Part 0. Set `user.name` and `user.email`, then commit again.
Nothing was lost.

```
fatal: not a git repository (or any of the parent directories): .git
```
You are not in a repository. `pwd` first; you are probably in your home
directory instead of `~/notes-app`.

```
CONFLICT (content): Merge conflict in README.md
```
Not an error. Open the file, remove the `<<<<<<<`, `=======` and `>>>>>>>`
lines and the version you do not want, then `git add` and `git commit`.

```
error: Your local changes to the following files would be overwritten by checkout
```
You have uncommitted work and are trying to switch branches. Either commit
it, or `git restore` it if it was a mistake.

```
nothing to commit, working tree clean
```
Not an error either. It means everything is saved. If you expected to see a
change, check you saved the file in nano.

---

## Homework

1. In `~/notes-app`, create a branch called `notes-about-me`.
2. On that branch, add a file `ABOUT.md` with three lines about why you are
   taking this course. Commit it.
3. Switch back to `main` and confirm `ABOUT.md` is not there.
4. Merge the branch into `main` and confirm it is.
5. Delete the branch.
6. Run `git log --oneline` and bring the output to the next session.

Tomorrow this repository goes to GitHub, and the branch-and-merge you just
did becomes a pull request that someone else reviews.
