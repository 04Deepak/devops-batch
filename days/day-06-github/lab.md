# Day 6 Lab: GitHub

Yesterday your repository existed in one place: your container. If it burned
down, your work went with it. Today it goes somewhere else as well, and
other people can see it, comment on it, and change it.

---

## Part 1: Your key, on GitHub

You made an SSH key on day 3. You are about to use it for real.

```bash
cat ~/.ssh/id_ed25519.pub
```

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... day 3 practice
```

Copy that whole line, including `ssh-ed25519` at the start and the comment
at the end.

In a browser, go to **github.com**, sign in, then your picture at the top
right, **Settings**, **SSH and GPG keys**, **New SSH key**. Title it
`devops batch container`, paste the key, and save.

Never paste the other file, `id_ed25519` with no `.pub`. That one stays on
your machine forever.

Check it worked, from your container:

```bash
ssh -T git@github.com
```

The first time it asks about authenticity; type `yes`. Then:

```
Hi yourusername! You've successfully authenticated, but GitHub does not provide shell access.
```

That sentence is a success, despite how it reads. It is GitHub saying it
knows who you are.

---

## Part 2: An empty repository on GitHub

In the browser, inside the batch organisation your instructor named, click
**New repository**.

- Name: `notes-app`
- Visibility: **Public**
- **Do not** tick "Add a README file". Do not add a `.gitignore` or a
  licence either.

That last point matters. You already have a repository with history. If
GitHub makes its own first commit, the two have nothing in common and your
first push is refused. You will see exactly that error in the clinic later.

GitHub now shows you a page of setup commands. Ignore it; the lab has them.

---

## Part 3: Connecting the two

A **remote** is a nickname for a repository somewhere else. Add one, using
your own organisation and username:

```bash
cd ~/notes-app
git remote add origin git@github.com:YOUR-ORG/notes-app.git
git remote -v
```

```
origin	git@github.com:YOUR-ORG/notes-app.git (fetch)
origin	git@github.com:YOUR-ORG/notes-app.git (push)
```

`origin` is just a name, and it is the conventional one for "the main place
this lives". It appears twice because git tracks fetching and pushing
separately.

Now send your history:

```bash
git push -u origin main
```

```
Enumerating objects: 9, done.
Counting objects: 100% (9/9), done.
Delta compression using up to 4 threads
Compressing objects: 100% (7/7), done.
Writing objects: 100% (9/9), 3.21 KiB | 1.07 MiB/s, done.
Total 9 (delta 1), reused 0 (delta 0), pack-reused 0
To github.com:YOUR-ORG/notes-app.git
 * [new branch]      main -> main
branch 'main' set up to track 'origin/main'.
```

Refresh the GitHub page. Your files are there, with yesterday's commit
messages.

`-u` is worth understanding, because you only type it once. It records that
your local `main` corresponds to `origin/main`, so from now on plain
`git push` and `git pull` know where to go.

---

## Part 4: A change, through a pull request

This is how work is done in every company you will join. Nobody commits
straight to `main`.

Make a branch:

```bash
git switch -c add-my-name
```

Add yourself to the README:

```bash
echo "" >> README.md
echo "Deployed by YOUR NAME in the December batch." >> README.md
git commit -am "Add my name to the README"
```

Push the branch:

```bash
git push -u origin add-my-name
```

```
Enumerating objects: 5, done.
Counting objects: 100% (5/5), done.
Writing objects: 100% (3/3), 345 bytes | 345.00 KiB/s, done.
Total 3 (delta 1), reused 0 (delta 0), pack-reused 0
remote:
remote: Create a pull request for 'add-my-name' on GitHub by visiting:
remote:      https://github.com/YOUR-ORG/notes-app/pull/new/add-my-name
remote:
To github.com:YOUR-ORG/notes-app.git
 * [new branch]      add-my-name -> add-my-name
branch 'add-my-name' set up to track 'origin/add-my-name'.
```

GitHub printed the link you need. Open it.

Title the pull request `Add my name to the README`, write one sentence of
description, and create it.

A pull request is a request, not a command: it says "here is my branch,
please look at it before it goes into main".

---

## Part 5: Review somebody else's

Swap repository addresses with the person next to you. Open their pull
request.

Click the **Files changed** tab. This is the view that matters: it shows
only what they changed, not the whole project.

Leave a comment on a specific line by hovering over it and clicking the blue
`+`. Write something real. "Looks good" is not a review; if you genuinely
have nothing to say, say what you checked:

> Checked that this only touches README.md and does not change app.py.

Then go to **Review changes**, choose **Approve**, and submit.

Now your own pull request has an approval on it. Merge it:

- Click **Merge pull request**, then **Confirm merge**.
- Then **Delete branch**, which GitHub offers. The work is in `main` now.

Bring the merge back to your container:

```bash
git switch main
git pull
```

```
remote: Enumerating objects: 1, done.
remote: Counting objects: 100% (1/1), done.
remote: Total 1 (delta 0), reused 0 (delta 0), pack-reused 0
Unpacking objects: 100% (1/1), done.
From github.com:YOUR-ORG/notes-app
   ce333d5..a7f2b91  main       -> origin/main
Updating ce333d5..a7f2b91
Fast-forward
 README.md | 2 ++
 1 file changed, 2 insertions(+)
```

Tidy up the branch locally, since it is gone on GitHub:

```bash
git branch -d add-my-name
```

That full circle, branch, push, pull request, review, merge, pull, is the
loop. Everything from here runs on top of it: on day 10 a robot starts
watching that loop, and on day 11 it starts building your application every
time you close it.

---

## Part 6: The convention for the rest of the batch

From today, in this repository:

- `main` always works. Never commit to it directly.
- One branch per change, named for the change: `add-dockerfile`,
  `fix-port`, not `test` or `new`.
- Every change reaches `main` through a pull request.
- Delete the branch after merging.

You will follow this for ten more days, so it becomes a habit rather than a
rule.

---

## Stretch task

Open a second pull request that changes only one line of the README, get it
reviewed by a different person, and merge it.

Then answer, by looking at **Files changed** on a merged pull request: how
would you find out who changed a specific line of `README.md` and why? Try:

```bash
git log -1 --format="%an %ad %s" -- README.md
```

---

## Before the next session: do this tonight

Tomorrow is Docker, on your own laptop, and fifteen people downloading the
same images over one wifi connection will cost the room most of an hour.

Install Docker Desktop tonight (the instructor will give you the link for
your operating system), then run these three commands at home:

```bash
docker pull python:3.12-slim
docker pull postgres:16
docker pull nginx:alpine
```

Each prints progress and ends with a line like
`Status: Downloaded newer image for python:3.12-slim`.

This is not optional homework. If you skip it, you will spend tomorrow's lab
watching a progress bar instead of learning Docker, and so will everyone
sitting near you.

---

## Catch-up block

Missed today? This gets you to the state day 7 starts from: your repository
on GitHub, with `main` pushed.

```bash
cd ~/notes-app
cat ~/.ssh/id_ed25519.pub
```

Add that key to GitHub, Settings, SSH and GPG keys. Then create an empty
public repository called `notes-app` in the batch organisation, with no
README, and:

```bash
git remote add origin git@github.com:YOUR-ORG/notes-app.git
git push -u origin main
ssh -T git@github.com
git remote -v
```

Then do Part 4 and Part 5 by hand with a classmate, because the pull request
loop is the part you cannot catch up on alone.

---

## Reset block

Pushed to the wrong place, or the remote address is wrong?

```bash
cd ~/notes-app
git remote remove origin
git remote add origin git@github.com:YOUR-ORG/notes-app.git
git remote -v
```

Removing a remote changes nothing about your commits; it only forgets an
address.

Local branch in a mess but GitHub is correct?

```bash
git fetch origin
git switch main
git reset --hard origin/main
```

`reset --hard` throws away every uncommitted change in your working tree.
Only use it when you are certain GitHub has the version you want.

---

## If you see this error, do this

```
git@github.com: Permission denied (publickey).
```
GitHub does not recognise your key. Check you pasted the `.pub` file, the
whole line, into GitHub, and that `ls -l ~/.ssh` shows the private key as
`600`. Test with `ssh -T git@github.com`.

```
 ! [rejected]        main -> main (fetch first)
error: failed to push some refs to 'github.com:YOUR-ORG/notes-app.git'
hint: Updates were rejected because the remote contains work that you do not
hint: have locally. This is usually caused by another repository pushing to
hint: the same ref. If you want to integrate the remote changes, use
hint: 'git pull' before pushing again.
```
GitHub has a commit you do not. Two usual causes: you ticked "Add a README
file" when creating the repository, or somebody else pushed first.

If it was the README tickbox, the easiest fix is to delete the repository on
GitHub and make it again with nothing in it.

If somebody else pushed, `git pull` as the hint says, resolve any conflict
exactly as you did yesterday, then push. Do not reach for `--force`: it
deletes their work and the whole room will know it was you.

```
fatal: 'origin' does not appear to be a git repository
```
The remote address is wrong, usually a typo in the organisation or
repository name. `git remote -v` to see it, then the reset block to fix it.

```
error: src refspec main does not match any
```
You have no commits yet, or your branch is not called `main`.
`git log --oneline` and `git branch` will tell you which.

```
Everything up-to-date
```
Not an error. You already pushed. If you expected a change, you probably did
not commit it: `git status`.

```
Your branch is ahead of 'origin/main' by 1 commit.
```
Not an error. You committed locally and have not pushed. `git push`.

---

## Homework

1. Make sure your `notes-app` repository on GitHub shows all of yesterday's
   commits plus today's merge.
2. Open one more pull request that adds a file `WHY.md` with two sentences
   about what you want to build after this course. Get it reviewed, merge
   it, pull it.
3. **Pull the three Docker images listed above.** This one matters most.
4. Bring the output of `git log --oneline` on `main` to the next session.
