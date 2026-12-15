# Day 1 Lab: The shell, paths, and files

You will finish this session able to move around a Linux machine, create
and read files, and edit a file, without touching a mouse.

Every command below is followed by what you should see. If your screen does
not match, stop and raise your hand. Do not continue past a step that did
not work.

---

## Part 0: Connect to your machine

You have been given three things: an address, a username, and a password.

**On macOS:** open Terminal (press Cmd+Space, type `terminal`, press Enter).

**On Windows:** open Windows Terminal (press the Start key, type
`terminal`, press Enter).

Then, on either one, type this and press Enter. Replace `student01` and the
address with the ones you were given.

```bash
ssh student01@203.0.113.10
```

The first time, it asks you something like this:

```
The authenticity of host '203.0.113.10' can't be established.
ED25519 key fingerprint is SHA256:aBcDeF...
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

Type `yes` and press Enter. Then type your password and press Enter. The
password does not appear as you type it, not even as dots. This is normal.
Type it and press Enter.

You are in when your prompt looks like this:

```
student01@devops-box:~$
```

### If your account is not ready yet

Work on your own laptop for today instead. Everything in this lab works
locally; from day 2 onward you need the server.

- **macOS:** open Terminal. You are already in a shell.
- **Windows:** open Git Bash (install Git for Windows first, accept every
  default). Windows PowerShell will not do, because its commands are
  different ones.

---

## Part 1: Where am I?

The shell always has a location: one directory it considers "here". Before
anything else, learn to ask where that is.

```bash
pwd
```

```
/home/student01
```

`pwd` means print working directory. That is your home directory.

Now list what is in it:

```bash
ls
```

It prints nothing. The directory is empty. An empty answer is still an
answer; the shell does not say "no files found".

Now list it properly:

```bash
ls -la
```

```
total 20
drwxr-x--- 2 student01 student01 4096 Dec 15 09:12 .
drwxr-xr-x 1 root      root      4096 Dec 15 09:12 ..
-rw-r--r-- 1 student01 student01  220 Mar 31  2024 .bash_logout
-rw-r--r-- 1 student01 student01 3771 Mar 31  2024 .bashrc
-rw-r--r-- 1 student01 student01  807 Mar 31  2024 .profile
```

Three things to notice:

- Files starting with a dot are hidden. `-a` shows them. They were always
  there.
- `.` is this directory. `..` is the directory above it. Both are real and
  you will use them constantly.
- `-l` is why you get one file per line with details instead of a list.

The flags combine: `ls -la` is `ls -l -a`. Order does not matter.

---

## Part 2: Moving around

Two ways to say where something is.

An **absolute path** starts with `/` and works from anywhere:

```bash
cd /etc
pwd
```

```
/etc
```

A **relative path** does not start with `/` and works from where you are:

```bash
cd ..
pwd
```

```
/
```

You went up one level, from `/etc` to `/`. Now look:

```bash
ls
```

You get around eighteen names, arranged in columns:

```
bin  boot  dev  etc  home  lib  media  mnt  opt
proc  root  run  sbin  srv  sys  tmp  usr  var
```

How they are arranged across the columns depends on how wide your window
is, so yours may not line up exactly like that. The names are what matter.
That is the whole machine. Everything on a Linux system lives under `/`.

Go home. All three of these do the same thing:

```bash
cd /home/student01
cd ~
cd
```

```bash
pwd
```

```
/home/student01
```

`~` is shorthand for your home directory. `cd` with nothing after it also
goes home. Use whichever you remember.

---

## Part 3: Making things

Make a directory and go into it:

```bash
mkdir notes
cd notes
pwd
```

```
/home/student01/notes
```

Create an empty file:

```bash
touch first.txt
ls -l
```

```
total 0
-rw-rw-r-- 1 student01 student01 0 Dec 15 09:20 first.txt
```

The `0` near the middle is the size. The file exists and is empty. The
letters at the front are permissions, and they are tomorrow's whole topic,
so do not worry about them yet; if yours read `-rw-r--r--` instead, nothing
is wrong.

Put something in it:

```bash
echo "hello from day 1" > first.txt
```

`echo` prints text. The `>` sends that text into a file instead of onto
your screen. Read it back:

```bash
cat first.txt
```

```
hello from day 1
```

Careful: `>` replaces the whole file. `>>` adds to the end of it.

```bash
echo "second line" >> first.txt
cat first.txt
```

```
hello from day 1
second line
```

---

## Part 4: Editing a file

`cat` reads. To change a file, use an editor. We use nano because it tells
you what the keys are.

```bash
nano first.txt
```

The file opens. Use the arrow keys, type a third line, then:

- Press Ctrl+O to write the file out. It asks for the filename; press Enter
  to accept.
- Press Ctrl+X to exit.

The bar at the bottom lists these. `^O` in that bar means Ctrl+O.

Check your change landed:

```bash
cat first.txt
```

```
hello from day 1
second line
your third line
```

---

## Part 5: Copy, move, delete

```bash
cp first.txt backup.txt
ls
```

```
backup.txt  first.txt
```

`cp` copies: the original stays. `mv` moves, which is also how you rename:

```bash
mv backup.txt second.txt
ls
```

```
first.txt  second.txt
```

`backup.txt` is gone because it became `second.txt`. Now delete it:

```bash
rm second.txt
ls
```

```
first.txt
```

There is no recycle bin. `rm` deletes the file, immediately, with no
confirmation and no undo. Read the filename twice before you press Enter.

---

## Stretch task

Finished early? Do this without using `cd` more than once.

Build this structure, using absolute paths only, and put a file with your
name in it in the deepest directory:

```
/home/student01/projects/batch-1/day-1/
```

Then prove it exists from your home directory in a single command. When
`ls` with a path shows it, you are done.

---

## Catch-up block

Missed today? Paste this into your shell to reach the state day 2 starts
from. Read each line before you run it, because tomorrow assumes you know
what these did.

```bash
cd ~
mkdir -p notes
cd notes
echo "hello from day 1" > first.txt
echo "second line" >> first.txt
echo "your third line" >> first.txt
cat first.txt
```

You should see the three lines. Then work through Part 1 to Part 5 above at
your own pace before the next session.

---

## Reset block

Broke something and want to start the lab clean? This deletes only your
`notes` directory and rebuilds it. It does not touch anything else.

```bash
cd ~
rm -rf ~/notes
mkdir ~/notes
cd ~/notes
pwd
```

```
/home/student01/notes
```

If your whole account is in a state you cannot explain, tell the instructor
before the next session. Rebuilding your container takes two minutes and
costs you nothing.

---

## If you see this error, do this

```
bash: cd: Documents: No such file or directory
```
The name is wrong or you are not where you think. Run `pwd`, then `ls`, and
check the spelling and the capital letters. `Documents` and `documents` are
two different names on Linux.

```
bash: nano: command not found
```
nano is not installed where you are. On the server, tell the instructor:
it is a one-line fix on their side. On your own laptop (Git Bash on
Windows), nano is not included, so do Part 4 on the server instead.

```
Permission denied (publickey,password).
```
Your username or password is wrong. Check the username in front of the `@`
first; that is the usual cause.

```
ssh: connect to host 203.0.113.10 port 22: Operation timed out
```
The address is wrong, or your network is blocking it. Tell the instructor
rather than retrying for ten minutes.

```
-bash: syntax error near unexpected token `newline'
```
You pasted a command that got broken across two lines, or your editor
turned a straight quote into a curly one. Retype it by hand.

---

## Homework

1. From your home directory, create `~/practice`, and inside it three files
   named `one.txt`, `two.txt` and `three.txt`, each containing one line of
   your choice.
2. Copy `one.txt` to `~/practice/copy-of-one.txt`.
3. Rename `three.txt` to `last.txt`.
4. Delete `two.txt`.
5. Run `ls -la ~/practice` and be ready to show the output at the start of
   the next session.

Everything you need is in Part 3 and Part 5 above. Do not look up new
commands; use the ones you ran today.
