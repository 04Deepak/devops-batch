# Day 3 Lab: Services, logs, and SSH keys

So far everything you ran stopped when you walked away. Today you make
something that keeps running, find out why it failed by reading instead of
guessing, and stop typing your password.

---

## Part 1: What is already running

Your machine is running services right now, started before you logged in.

```bash
systemctl list-units --type=service --state=running
```

```
  UNIT                     LOAD   ACTIVE SUB     DESCRIPTION
  cron.service             loaded active running Regular background program processing daemon
  dbus.service             loaded active running D-Bus System Message Bus
  ssh.service              loaded active running OpenBSD Secure Shell server
  systemd-journald.service loaded active running Journal Service
```

Your list will differ. `ssh.service` is the one that let you log in; if it
stopped, you would be locked out.

Look at one in detail:

```bash
systemctl status ssh
```

```
● ssh.service - OpenBSD Secure Shell server
     Loaded: loaded (/usr/lib/systemd/system/ssh.service; enabled; preset: enabled)
     Active: active (running) since Mon 2026-12-15 09:10:12 UTC; 2h 3min ago
       Docs: man:sshd(8)
   Main PID: 28 (sshd)
      Tasks: 1 (limit: 4613)
     Memory: 2.1M
        CPU: 48ms
     CGroup: /system.slice/ssh.service
             └─28 "sshd: /usr/sbin/sshd -D [listener] 0 of 10-100 startups"
```

Press `q` to get out, the same key as `top`.

Four things in there matter, and you will read them again on day 12 when a
container will not start:

- `Loaded:` where its configuration came from, and whether it starts at
  boot (`enabled`) or not (`disabled`).
- `Active:` whether it is running right now, and since when.
- `Main PID:` the process id, same idea as yesterday.
- The last lines: the most recent log output. systemd shows you the logs
  without being asked.

---

## Part 2: Make your own service

A service is a text file describing what to run. First, the thing to run:

```bash
sudo nano /usr/local/bin/heartbeat.sh
```

Type exactly this:

```bash
#!/bin/bash
while true; do
  echo "heartbeat from $(whoami) at $(date)"
  sleep 10
done
```

Save with Ctrl+O, Enter, then Ctrl+X. Make it executable, which you learned
yesterday:

```bash
sudo chmod +x /usr/local/bin/heartbeat.sh
```

Now the unit file that tells systemd about it:

```bash
sudo nano /etc/systemd/system/heartbeat.service
```

```
[Unit]
Description=Heartbeat for day 3

[Service]
ExecStart=/usr/local/bin/heartbeat.sh
Restart=always

[Install]
WantedBy=multi-user.target
```

Three sections, and for now you only need to know one line: `ExecStart` is
what gets run. The path must be absolute. systemd does not know what
directory you are standing in and does not care.

Tell systemd to re-read its files, then start it:

```bash
sudo systemctl daemon-reload
sudo systemctl start heartbeat
systemctl status heartbeat
```

```
● heartbeat.service - Heartbeat for day 3
     Loaded: loaded (/etc/systemd/system/heartbeat.service; disabled; preset: enabled)
     Active: active (running) since Mon 2026-12-15 11:20:41 UTC; 3s ago
   Main PID: 512 (heartbeat.sh)
      Tasks: 2 (limit: 4613)
     CGroup: /system.slice/heartbeat.service
             ├─512 /bin/bash /usr/local/bin/heartbeat.sh
             └─517 sleep 10

Dec 15 11:20:41 devops-box systemd[1]: Started heartbeat.service - Heartbeat for day 3.
Dec 15 11:20:41 devops-box heartbeat.sh[512]: heartbeat from root at Mon Dec 15 11:20:41 UTC 2026
```

Press `q`. The `Memory`, `CPU` and `Tasks` numbers differ on every machine,
so do not compare those. Notice `disabled` on the `Loaded:` line: it is running now, but
it would not come back after a reboot. That is what `enable` is for:

```bash
sudo systemctl enable heartbeat
```

```
Created symlink /etc/systemd/system/multi-user.target.wants/heartbeat.service → /etc/systemd/system/heartbeat.service.
```

`start` means now. `enable` means at boot. They are different, and mixing
them up is why a service "disappears" after a restart.

---

## Part 3: Reading the logs

Your service is printing a line every ten seconds. Where does it go?

```bash
journalctl -u heartbeat
```

```
Dec 15 11:20:41 devops-box systemd[1]: Started heartbeat.service - Heartbeat for day 3.
Dec 15 11:20:41 devops-box heartbeat.sh[512]: heartbeat from root at Mon Dec 15 11:20:41 UTC 2026
Dec 15 11:20:51 devops-box heartbeat.sh[512]: heartbeat from root at Mon Dec 15 11:20:51 UTC 2026
```

`-u` means one unit. Without it you get everything on the machine, which is
a lot.

Watch it live:

```bash
journalctl -u heartbeat -f
```

A new line appears every ten seconds. Press Ctrl+C to stop watching. Ctrl+C
means "stop this", and it is not the same as `q`.

The two options you will use for the rest of the course:

```bash
journalctl -u heartbeat -n 20
```

```bash
journalctl -u heartbeat --since "10 minutes ago"
```

`-n 20` is the last twenty lines. `--since` takes plain English like that.

Some programs still write to files instead of the journal:

```bash
ls /var/log
```

```
README  alternatives.log  apt  bootstrap.log  btmp  dpkg.log
faillog  journal  lastlog  private  wtmp
```

When a program is not in the journal, this is where to look.

Now stop your service:

```bash
sudo systemctl stop heartbeat
systemctl status heartbeat
```

The `Active:` line now reads `inactive (dead)`. The logs stay; stopping a
service does not erase its history.

---

## Part 4: SSH keys

Typing your password every time is slow and gets worse when you have ten
machines. A key pair fixes it: a private half that never leaves your
machine, and a public half you give away.

Make a pair:

```bash
ssh-keygen -t ed25519 -C "day 3 practice"
```

Press Enter three times, accepting the default path and an empty
passphrase.

```
Generating public/private ed25519 key pair.
Enter file in which to save the key (/home/student01/.ssh/id_ed25519):
Enter passphrase (empty for no passphrase):
Enter same passphrase again:
Your identification has been saved in /home/student01/.ssh/id_ed25519
Your public key has been saved in /home/student01/.ssh/id_ed25519.pub
The key fingerprint is:
SHA256:7bQ... day 3 practice
```

Look at both halves:

```bash
ls -l ~/.ssh
```

```
total 8
-rw------- 1 student01 student01 387 Dec 15 11:30 id_ed25519
-rw-r--r-- 1 student01 student01  87 Dec 15 11:30 id_ed25519.pub
```

The byte counts depend on the comment you typed, so yours will be a few
bytes different. The permissions will not be.

Read those permissions with yesterday's eyes. The private key is `600`:
owner only. The public one is `644`: anyone may read it. That is the whole
design, visible in one listing.

```bash
cat ~/.ssh/id_ed25519.pub
```

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... day 3 practice
```

That is the half you hand out. Never `cat` the other one anywhere.

Authorise your own key for your own account:

```bash
cat ~/.ssh/id_ed25519.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
ls -l ~/.ssh/authorized_keys
```

```
-rw------- 1 student01 student01 87 Dec 15 11:32 authorized_keys
```

Now open a second terminal and connect again. It should not ask for a
password this time.

Keep this key. You use the same one on day 6 to push to GitHub.

---

## Stretch task

Make a second service called `clock` that writes only the time, once a
minute, and have it start automatically.

1. Write the script at `/usr/local/bin/clock.sh`.
2. Write the unit at `/etc/systemd/system/clock.service`.
3. `daemon-reload`, `start`, and `enable` it.
4. Prove it works with `journalctl -u clock -f`.

Then answer, without looking it up: what is the difference between what
`start` did and what `enable` did?

---

## Catch-up block

Missed today? This gets you to the state day 4 starts from: a running
service to point a browser at, and a key pair.

```bash
sudo tee /usr/local/bin/heartbeat.sh > /dev/null <<'SCRIPT'
#!/bin/bash
while true; do
  echo "heartbeat from $(whoami) at $(date)"
  sleep 10
done
SCRIPT
sudo chmod +x /usr/local/bin/heartbeat.sh
sudo tee /etc/systemd/system/heartbeat.service > /dev/null <<'UNIT'
[Unit]
Description=Heartbeat for day 3

[Service]
ExecStart=/usr/local/bin/heartbeat.sh
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
sudo systemctl daemon-reload
sudo systemctl start heartbeat
systemctl status heartbeat --no-pager
ssh-keygen -t ed25519 -N "" -C "day 3 practice" -f ~/.ssh/id_ed25519
cat ~/.ssh/id_ed25519.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

The `tee` lines above write the same files you would have written in nano.
Read them before running them, and go back through Part 2 and Part 4 by
hand afterwards, because typing it is the lesson.

---

## Reset block

Service in a state you cannot explain?

```bash
sudo systemctl stop heartbeat
sudo systemctl disable heartbeat
sudo rm -f /etc/systemd/system/heartbeat.service
sudo systemctl daemon-reload
systemctl status heartbeat --no-pager
```

```
Unit heartbeat.service could not be found.
```

That is the clean state. Start Part 2 again from the top.

SSH keys in a mess? Delete them and make them again; nothing else depends
on them yet:

```bash
rm -f ~/.ssh/id_ed25519 ~/.ssh/id_ed25519.pub
```

Do not delete `~/.ssh/authorized_keys` unless the instructor tells you to.
That file is how you get in.

---

## If you see this error, do this

```
Failed to start heartbeat.service: Unit heartbeat.service not found.
```
systemd has not read your file yet. Run `sudo systemctl daemon-reload`,
then try again. If it still says this, check the filename is exactly
`/etc/systemd/system/heartbeat.service`.

**`systemctl start` printed nothing, but the service is not running.**
This is the normal case and it catches everyone. systemd reports success
the moment it launches your command; if your command then dies, only the
journal knows. Run `journalctl -u heartbeat -n 20` and look for a line like
this:

```
heartbeat.service: Main process exited, code=exited, status=203/EXEC
heartbeat.service: Failed with result 'exit-code'.
```

`203/EXEC` means systemd could not execute the file at all: the path in
`ExecStart` is wrong, or the file is not executable. Check both with
`ls -l` on that exact path.

Any other `status=` number means your script started and then failed on its
own. The journal lines above it are your script's own output, and that is
where the answer is.

```
Permission denied (publickey).
```
Your key is not authorised, or its permissions are too open. Check
`ls -l ~/.ssh`: the private key must be `600`.

```
WARNING: UNPROTECTED PRIVATE KEY FILE!
```
Your private key is readable by others. `chmod 600 ~/.ssh/id_ed25519`. SSH
refuses to use a key anyone can read, on purpose.

---

## Homework

1. Write a service called `greeting` that prints a line of your choice every
   30 seconds. Start it and enable it.
2. Show its last 10 log lines with `journalctl`.
3. Break it on purpose: change `ExecStart` to a path that does not exist,
   `daemon-reload`, and start it. Save the error message you get.
4. Fix it, and confirm it is running again.
5. Bring the error message from step 3 to the next session.

Step 3 is the point of the homework. Breaking it yourself and reading what
the machine says is the skill, not the service.
