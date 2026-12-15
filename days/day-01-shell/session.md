# Day 1 Session: The shell, paths, and files

**Student handout:** `lab.md` in this directory. Hand it out at the start;
every command they need is in it with the output they should see.

---

## Before the room arrives

- [ ] Every student has a container, a username, and a password written
      down somewhere you can read out.
- [ ] **nano is installed in the container image.** Verified: a plain
      Ubuntu 24.04 base does not include it, and Part 4 of the lab is
      entirely nano. Check with `which nano` inside one container. If it is
      missing, `apt-get install -y nano` in the image before class, not
      during.
- [ ] You have SSHed into one student container yourself today, from the
      room's wifi, not from home.
- [ ] Your own terminal font size is large enough to read from the back.
      Do this before you need it.

If accounts are not ready, the lab has a fallback section and today still
works on student laptops. Day 2 does not, so fix it tonight.

---

## 15 min: Open

No recap today. Instead:

- What they will be able to do in three hours: move around a Linux machine,
  create and read files, edit a file, without a mouse.
- What the 15 days build to: one application they deploy themselves. Say it
  once, do not dwell.
- The one rule for every lab: when your screen does not match the handout,
  stop and raise your hand. Do not run the next command. Say that twice.

---

## 45 min: Setup and what a shell actually is

Setup takes the first slot today because there is no day before this one.

**Get everyone connected (about 25 min).** Walk the room. Expect three
failures, in this order of frequency: wrong username, password typed into a
window that was not the terminal, and a student who cannot find Terminal at
all. The password not appearing as they type is the single most common
panic; announce it before anyone types.

**Then, with everyone at a prompt (about 20 min).** Explain the shell by
contrast, not definition:

- A shell is a program that reads what you type and runs it. That is all it
  is. There is nothing clever happening.
- They already know a file manager. The shell does the same jobs: look in a
  folder, open a file, copy a file, delete a file. Same jobs, typed.
- Why anyone bothers: it works over a wire with no screen, it can be
  repeated exactly, and it can be written down and handed to someone else.
  Every one of those matters for the next 14 days.
- The prompt is the shell saying "I am ready". `student01@devops-box:~$`
  reads as: you are student01, on devops-box, in your home directory.

Then type `pwd`, `ls`, and `ls -la` on screen while they watch, and explain
the three things in the listing: hidden dotfiles, `.` and `..`, and that
`-la` is just two flags joined. Do not go further. They do the rest.

---

## 75 min: Student lab

Hand over to `lab.md`, Part 1 to Part 5. Circulate the whole time; do not
sit down.

Pace markers, so you know whether to slow down:

- 20 min in, the room should be at the end of Part 2 (moving around).
- 45 min in, end of Part 3 (making things).
- 60 min in, out of nano and into Part 5.

Watch for these, which do not look like errors to a beginner:

- Typing into a window that is not the terminal.
- Not pressing Enter.
- `cd` into a file instead of a directory.
- Getting stuck inside nano and being too embarrassed to say so. Check
  every screen for the nano bar; more students are stuck there than will
  tell you.

The fast third goes to the stretch task at the end of the handout. Give it
to them by name rather than letting them idle, because on day 1 an idle
student starts exploring the filesystem and finds something to break.

---

## 25 min: Breakage clinic

Do these yourself, on the projector, from a clean home directory. Cause the
error on purpose, read it out, then fix it. The point is not the fix. The
point is that the error text told you what was wrong and they can read it.

### Breakage 1: the name is not the name you think

```bash
cd ~
mkdir Documents
cd documents
```

```
-bash: cd: documents: No such file or directory
```

Ask the room why, before you answer. Then: Linux filenames are
case-sensitive, and `Documents` and `documents` are two different names.
Fix by typing the capital D.

Then the second half, which is the same lesson in a different costume:

```bash
touch "my file.txt"
cat my file.txt
```

```
cat: my: No such file or directory
cat: file.txt: No such file or directory
```

Two errors from one command. The space split it into two filenames, so
`cat` dutifully looked for both. This is why spaces in filenames are a
problem and why quoting exists.

```bash
cat "my file.txt"
```

### Breakage 2: my file disappeared

```bash
cd ~/notes
echo content > report.txt
cd /etc
ls report.txt
```

```
ls: cannot access 'report.txt': No such file or directory
```

Say out loud: "the file is gone." Let that sit. Then `pwd`, and the room
sees `/etc`. The file was never gone; you walked away from it. This is the
most common beginner panic of the whole course, and `pwd` is the answer to
most of them.

```bash
pwd
cd ~/notes
ls report.txt
```

### Breakage 3: nano saved nothing

Open nano from one directory, having created the file in another:

```bash
cd /tmp
nano report.txt
```

Type a line, Ctrl+O, Enter, Ctrl+X. Then:

```bash
cd ~/notes
cat report.txt
```

```
content
```

Your edit is not there. Nothing was lost and nano did nothing wrong: there
are now two files called `report.txt`, in two directories, and you edited
the other one.

```bash
cat /tmp/report.txt
```

Close it with the rule: a filename with no path means "in the directory I
am standing in". That sentence explains all three breakages today, and it
will explain a Docker build context on day 8.

---

## 20 min: Homework brief and questions

Homework is at the end of `lab.md`: create `~/practice`, three files, then
copy, rename and delete. It only uses commands from today.

Say explicitly: do it tonight, not tomorrow morning. Tomorrow opens by
reviewing it, and day 2 builds directly on having those files.

Take questions. Then show them, in one line, where they are going: tomorrow
they find out what those `-rw-rw-r--` letters mean, and why some commands
refuse to run without `sudo`.
