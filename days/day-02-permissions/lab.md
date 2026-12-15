# Day 2 Lab: Permissions, users, and processes

Yesterday you could move around and make files. Today you find out who you
are, what you are allowed to do, and what is running.

Same rule as yesterday: if your screen does not match, stop and raise your
hand.

---

## Part 1: Who am I?

```bash
whoami
```

```
student01
```

More detail:

```bash
id
```

```
uid=1001(student01) gid=1001(student01) groups=1001(student01),27(sudo)
```

Your numbers may differ from the example. What matters is the shape: you
have a user id, a group of your own, and a list of extra groups. `sudo` in
that list is what lets you borrow administrator rights later in this lab.

---

## Part 2: Reading `ls -l`, field by field

```bash
cd ~/notes
ls -l first.txt
```

```
-rw-rw-r-- 1 student01 student01 45 Dec 15 09:20 first.txt
```

Read it left to right:

| Field | Example | Meaning |
|---|---|---|
| type | `-` | `-` is a file, `d` is a directory |
| owner | `rw-` | what the owner may do: read, write, not execute |
| group | `rw-` | what the owning group may do |
| others | `r--` | what everyone else may do |
| links | `1` | ignore this one today |
| owner | `student01` | who owns it |
| group | `student01` | which group owns it |
| size | `44` | bytes |
| time | `Dec 15 09:20` | last changed |
| name | `first.txt` | the name |

Three permissions, three audiences, in that order: owner, group, others.
`r` read, `w` write, `x` execute.

Check a directory for contrast:

```bash
ls -ld ~/notes
```

```
drwxrwxr-x 2 student01 student01 4096 Dec 15 09:20 /home/student01/notes
```

It starts with `d`. On a directory, `x` means you are allowed to go into
it, which is why directories usually have it and files usually do not.

---

## Part 3: Changing permissions

Make a file nobody but you can read:

```bash
chmod 600 first.txt
ls -l first.txt
```

```
-rw------- 1 student01 student01 45 Dec 15 09:20 first.txt
```

The three digits are owner, group, others. Each digit adds up from:

```
4 = read
2 = write
1 = execute
```

So `6` is `4+2`, read and write. `600` means owner read and write, group
nothing, others nothing. Two more to try:

```bash
chmod 644 first.txt
ls -l first.txt
```

```
-rw-r--r-- 1 student01 student01 45 Dec 15 09:20 first.txt
```

```bash
chmod 755 first.txt
ls -l first.txt
```

```
-rwxr-xr-x 1 student01 student01 45 Dec 15 09:20 first.txt
```

`644` is the normal setting for a file. `755` is the normal setting for
something you want to run, and for directories.

The other way to say it, which reads better when you want one change:

```bash
chmod -x first.txt
ls -l first.txt
```

```
-rw-r--r-- 1 student01 student01 45 Dec 15 09:20 first.txt
```

`chmod -x` removes execute. `chmod +x` adds it. `chmod u+w` adds write for
the owner only. Use numbers when you want to set everything at once, and
letters when you want to change one thing.

---

## Part 4: Who owns it

Try to give your file away:

```bash
chown root first.txt
```

```
chown: changing ownership of 'first.txt': Operation not permitted
```

You cannot. Changing ownership is an administrator's job, and you are not
one. That is the whole point of the next part.

---

## Part 5: sudo

`sudo` runs one command as the administrator.

```bash
sudo chown root first.txt
```

It asks for your password the first time. Type it and press Enter; it still
does not appear as you type.

```bash
ls -l first.txt
```

```
-rw-r--r-- 1 root student01 45 Dec 15 09:20 first.txt
```

The owner is now `root`. Now look what that cost you:

```bash
echo "another line" >> first.txt
```

```
bash: first.txt: Permission denied
```

You own the directory but not the file, and the file's group and others
have no write permission. Give it back to yourself:

```bash
sudo chown student01 first.txt
echo "another line" >> first.txt
cat first.txt
```

```
hello from day 1
second line
your third line
another line
```

Two things to carry from this:

- `sudo` is not a word you add when a command fails. It means "do this as
  the administrator", and you should know why you need it before you type
  it.
- A command that fails with `Permission denied` is telling you something
  true. Read it before you reach for `sudo`.

---

## Part 6: Installing software

Software comes from a package repository. First refresh the list of what is
available:

```bash
sudo apt update
```

```
Hit:1 http://archive.ubuntu.com/ubuntu noble InRelease
Get:2 http://archive.ubuntu.com/ubuntu noble-updates InRelease [126 kB]
...
Reading package lists... Done
```

The exact lines vary. The last line is the one you want to see.

Now install something small:

```bash
sudo apt install -y tree
```

The last lines look like this:

```
Setting up tree (2.1.1-2ubuntu3) ...
Processing triggers for man-db (2.12.0-4build2) ...
```

Use it, because it shows you yesterday's work in one picture:

```bash
tree ~
```

```
/home/student01
├── notes
│   └── first.txt
└── practice
    ├── copy-of-one.txt
    ├── last.txt
    └── one.txt

3 directories, 4 files
```

`apt update` refreshes the list of available software. `apt install`
installs from that list. Running install without ever running update is the
most common reason a package "does not exist".

---

## Part 7: What is running

```bash
ps aux | head -5
```

Your lines will not match anyone else's, because every machine is running
different things. It looks roughly like this:

```
USER         PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND
root           1  0.0  0.0   2800  1664 ?        Ss   09:10   0:00 /bin/bash
root          28  0.0  0.0   4400  3456 ?        Ss   09:10   0:00 sshd: student01
student01     41  0.0  0.0   4788  4096 pts/0    Ss   09:12   0:00 -bash
```

The first line is the header, so `head -5` gives you four processes. The
column that matters most is `PID`, the process id. It is how you refer
to a running program.

Start something that keeps running, in the background:

```bash
sleep 300 &
```

```
[1] 142
```

That number is its PID. Find it again:

```bash
ps aux | grep sleep
```

```
student01    142  0.0  0.0   2736  1280 pts/0    S    09:25   0:00 sleep 300
student01    144  0.0  0.0   4024  2048 pts/0    S+   09:25   0:00 grep --color=auto sleep
```

Note the second line: your own `grep` shows up in the list, because it was
running when the list was taken. That confuses everyone once.

Stop it, using the PID from your own screen, not the one printed here:

```bash
kill 142
```

```
[1]+  Terminated              sleep 300
```

Confirm it is gone:

```bash
ps aux | grep sleep
```

Only the `grep` line comes back.

`top` shows the same information, live, sorted by what is using the
machine. Open it and press `q` to quit:

```bash
top
```

Press `q`. Students who do not know `q` sit there until someone tells them,
so learn it now.

---

## Stretch task

Write a script that prints the date and who is logged in, make it
executable, and run it from an absolute path.

1. Create `~/scripts/status.sh`.
2. Put two commands in it: `date` and `whoami`.
3. Make it executable with `chmod`.
4. Run it as `/home/student01/scripts/status.sh`, not as `./status.sh`.

If it says `Permission denied`, you skipped step 3. That is the first
breakage of the clinic and you found it yourself.

---

## Catch-up block

Missed today? Paste this to reach the state day 3 starts from, then work
through Part 1 to Part 7 above.

```bash
cd ~
sudo apt update
sudo apt install -y tree
mkdir -p ~/notes
cd ~/notes
echo "hello from day 1" > first.txt
chmod 644 first.txt
ls -l first.txt
id
```

You should see your file at `-rw-r--r--` and your own user and groups.

---

## Reset block

Permissions in a mess, or a file you can no longer write to?

```bash
cd ~
sudo chown -R student01:student01 /home/student01
chmod -R u+rwX /home/student01
ls -l ~/notes
```

That makes you the owner of everything in your home directory again and
gives yourself read and write back. If `sudo` itself is what stopped
working, tell the instructor; that is a container rebuild, not something
you can fix from inside.

---

## If you see this error, do this

```
bash: ./status.sh: Permission denied
```
The execute bit is missing. `chmod +x status.sh`, then run it again.

```
chown: changing ownership of 'first.txt': Operation not permitted
```
You are not the administrator. Put `sudo` in front, once you can say why
you need it.

```
E: Unable to locate package tree
```
You have not run `sudo apt update` in this container yet. Run it, then
install again.

```
E: Could not get lock /var/lib/dpkg/lock-frontend. It is held by process 182 (apt-get)
E: Unable to acquire the dpkg frontend lock (/var/lib/dpkg/lock-frontend), is another process using it?
```
Another install is already running, and apt tells you which process holds
it. Wait for that one to finish, then run yours again. Do not delete the
lock file; you will break the package system and need a rebuild.

```
bash: sudo: command not found
```
Your container is missing sudo entirely. Tell the instructor; you cannot
fix this one from inside.

```
student01 is not in the sudoers file.
```
Same thing: your account has not been given administrator rights. Tell the
instructor.

---

## Homework

1. Create `~/homework2/secret.txt` with one line in it, and set its
   permissions so only you can read and write it. Prove it with `ls -l`.
2. Create `~/homework2/public.txt` and set it so everyone can read it but
   only you can change it.
3. Write a script `~/homework2/hello.sh` that prints your name, make it
   executable, and run it from its absolute path.
4. Start a `sleep 600` in the background, find its PID with `ps aux`, and
   kill it. Write down the PID you used.

Bring the output of `ls -l ~/homework2` to the next session.
