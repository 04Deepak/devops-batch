# Day 2 Session: Permissions, users, and processes

**Student handout:** `lab.md` in this directory.

---

## Before the room arrives

- [ ] **Every student's account is in the `sudo` group.** Verified: without
      it, Part 4 onward of the lab is dead. Check with `id student01`
      inside a container; you want `27(sudo)` in the group list.
- [ ] `sudo` and `nano` are installed in the image. A plain Ubuntu base has
      neither.
- [ ] The containers can reach the network, or `apt update` fails for
      fifteen people at once and you have no lab.
- [ ] Decide now whether you are installing `tree` live or have pre-baked it
      into the image. Fifteen students running `apt install` against 4 vCPU
      at the same moment is the pinch point named in the design. `tree` is
      small enough to be fine; nothing bigger is.

---

## 15 min: Recap

Homework was `~/practice` with three files, one copied, one renamed, one
deleted. Ask for `ls -la ~/practice` from two students, on screen.

Then re-run yesterday's one command that matters most, together:

```bash
pwd
```

Anyone whose environment is broken runs the reset block in `lab.md` from
yesterday now, not during the lab.

---

## 45 min: Concept and live demo

The idea, in one sentence: every file has an owner, a group, and three sets
of permissions, and every command you run is checked against them.

Type these on screen and narrate:

```bash
whoami
id
ls -l ~/notes/first.txt
```

Walk the `ls -l` line field by field. Do this slowly; it is the single
densest piece of output in the first week, and students who cannot read it
will not be able to debug a container on day 7 either.

Then the model they need:

- Three audiences, in order: owner, group, everyone else.
- Three permissions each: read, write, execute.
- `4 2 1` adds up to the digit. `644` is the normal file. `755` is the
  normal thing-you-can-run.
- On a directory, `x` means "may enter", not "may run".

Demonstrate `chmod 600`, `chmod 644`, `chmod +x`, and `chmod -x` on screen,
showing the `ls -l` line after each one.

Then `sudo`, framed carefully: it means "run this one command as the
administrator". Say the thing they most need to hear: `sudo` is not a word
you add when something fails. A `Permission denied` is information. Read it
first.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 7. Circulate.

Pace markers:

- 20 min in, through Part 3 (chmod).
- 40 min in, through Part 5 (sudo).
- 60 min in, into Part 7 (processes).

Watch for:

- Students who `sudo` everything the moment anything fails. Stop that
  today, it is far harder to unteach on day 7.
- A student who has locked themselves out of their own file with
  `chmod 000`. The reset block in `lab.md` fixes it.
- `top` with no way out. Teach `q` out loud before the lab, not during.

Fast third goes to the stretch task: a script, made executable, run from an
absolute path. It walks them straight into breakage 1 on their own, which is
the best possible outcome.

---

## 25 min: Breakage clinic

### Breakage 1: Permission denied on your own script

```bash
mkdir -p ~/scripts
printf 'date\nwhoami\n' > ~/scripts/status.sh
/home/student01/scripts/status.sh
```

```
bash: /home/student01/scripts/status.sh: Permission denied
```

Ask: who owns this file? You do. Can you read it? Yes. So why is it denied?
Show `ls -l`: there is no `x`. A file you own is still not a file you may
execute.

```bash
chmod +x ~/scripts/status.sh
/home/student01/scripts/status.sh
```

```
Tue Dec 15 07:13:44 UTC 2026
student01
```

This is the first thing they will hit on their own, which is why it is
first.

### Breakage 2: the edit that will not save

Make a file root's, then try to change it as yourself:

```bash
cd ~/notes
sudo chown root:root first.txt
sudo chmod 644 first.txt
echo "my edit" >> first.txt
```

```
bash: first.txt: Permission denied
```

Now do the same thing in nano, which is where it actually bites them:

```bash
nano first.txt
```

Type a line. Press Ctrl+O to save. nano reports at the bottom:

```
[ Error writing first.txt: Permission denied ]
```

Make the point: nano let you type for five minutes and only told you at the
end. Nothing you typed was saved. The permissions were readable all along
with `ls -l`.

```bash
sudo chown student01:student01 first.txt
```

### Breakage 3: apt, two ways

First, install without ever updating. On a container whose package lists
have never been refreshed:

```bash
sudo apt install -y tree
```

```
E: Unable to locate package tree
```

The package exists. Your machine has never been told it exists.

```bash
sudo apt update
sudo apt install -y tree
```

Second, the lock. Open a second terminal, start an install there, and while
it runs, start another in the first:

```bash
sudo apt install -y vim
```

```
E: Could not get lock /var/lib/dpkg/lock-frontend. It is held by process 182 (apt-get)
E: Unable to acquire the dpkg frontend lock (/var/lib/dpkg/lock-frontend), is another process using it?
```

Two points: apt names the process holding the lock, and the answer is to
wait. Say clearly that deleting the lock file breaks the package system and
earns them a container rebuild. Students find that advice on the internet
and follow it.

If the second install finishes too fast to collide, skip it and just read
the message out. It is the message they need to recognise, not the race.

---

## 20 min: Homework brief and questions

Homework is at the end of `lab.md`: a file only they can read, a file
everyone can read, an executable script, and a background process they find
and kill.

Point forward: tomorrow they make something that keeps running after they
log out, and find out why it failed by reading the logs instead of guessing.

---

## The days 1 and 2 practical

Twelve marked tasks covering both days, in a throwaway Ubuntu container,
one per candidate. Pass mark 9. Sit it at the end of today, or at the start
of day 3 as the recap.

Build it once on the server, install the wrapper, and let them start their
own: `tests/linux-days-1-2/README.md` has the four commands. Practice mode
prints hints and will give the answers, so hand that mode out afterwards
for revision, not before.

One task needs network access, because installing a package is one of the
things day 2 taught. Check the server can reach the archive before the
room tries it fifteen times at once.
