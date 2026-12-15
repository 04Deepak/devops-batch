# Day 3 Session: Services, logs, and SSH keys

**Student handout:** `lab.md` in this directory.

> **This is one of the two compressible days.** If the batch is behind by
> day 11, the 25 minutes to cut from this session is Part 2, writing the
> unit file by hand. Keep Part 1 (`systemctl status`) and Part 3
> (`journalctl`): days 12 and 13 depend on students being able to read a
> status block and find a log. The unit file itself is never needed again.

---

## Before the room arrives

- [ ] **Each student's container runs its own sshd and they connect to it
      directly.** Part 4 is only real if the machine they log into is the
      machine they add the key to. If instead they SSH to the host and
      `lxc exec` inward, say so at the start of Part 4 and have them add
      the key on the host account instead.
- [ ] `systemctl status ssh` works inside a container. In LXD it does;
      verified separately that a plain Docker container cannot run systemd
      at all without privileged mode, so do not test this on Docker and
      assume it transfers.
- [ ] `iproute2` is installed, for `ss`. Breakage 2 needs it, and day 4
      needs it for the whole session.

---

## 15 min: Recap

Homework was a file only they can read, a world-readable file, an
executable script, and a killed background process. Ask for
`ls -l ~/homework2` on screen from one student.

The one command to re-run together, because today is built on it:

```bash
ls -l ~/.ssh
```

Most will have no such directory yet. That is fine; say that by the end of
today they will, and the permissions on what is inside it will matter.

---

## 45 min: Concept and live demo

The frame: until now, everything they ran died when they closed the
terminal. A service is a program the machine runs on its own behalf, and
keeps running.

Demonstrate in this order:

```bash
systemctl list-units --type=service --state=running
systemctl status ssh
```

On the `status ssh` output, point at four things and no more: `Loaded`,
`Active`, `Main PID`, and the log lines at the bottom. Say the sentence
they need on day 12: **systemd shows you the logs without being asked, and
so does Kubernetes.** The shape of this output is the shape of
`kubectl describe pod`.

Then write a unit live, on screen, and say the three things that matter:
`ExecStart` is what runs, the path is absolute, and `daemon-reload` is how
systemd learns the file exists.

Then the distinction that costs people hours:

- `start` means now.
- `enable` means at boot.
- Neither implies the other.

Finally, keys. Explain by the asymmetry, not the cryptography: there are
two halves, one you keep forever and never show anyone, one you paste
everywhere. The permissions on the private half are enforced by ssh itself,
which they will see in the clinic.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 4. Circulate.

Pace markers:

- 25 min in, the heartbeat service is running for most of the room.
- 45 min in, through `journalctl`.
- 55 min in, into Part 4 and generating keys.

Watch for:

- A unit file saved to the wrong path. `/etc/systemd/system/` exactly.
- Forgetting `daemon-reload` and concluding systemd is broken.
- `journalctl -f` left running, so the student thinks their terminal has
  frozen. Ctrl+C, and say it out loud: Ctrl+C is stop, `q` is quit, they
  are not the same key.
- Anyone pasting their private key anywhere. Stop that immediately and
  loudly; it is the one habit from today that can actually hurt them.

Fast third: the `clock` service in the stretch task, then the question
about `start` versus `enable`. Make them answer it in words.

---

## 25 min: Breakage clinic

### Breakage 1: the service that says nothing and does nothing

Write a unit with a typo in the path, on purpose:

```bash
sudo nano /etc/systemd/system/broken.service
```

```
[Unit]
Description=Broken on purpose

[Service]
ExecStart=/usr/local/bin/hartbeat.sh
```

Note the missing `e`. Then:

```bash
sudo systemctl daemon-reload
sudo systemctl start broken
```

**Nothing is printed.** Let the silence sit for a few seconds, because that
silence is the lesson. Ask the room whether it worked. Then:

```bash
systemctl is-active broken
journalctl -u broken -n 4
```

```
broken.service: Main process exited, code=exited, status=203/EXEC
broken.service: Failed with result 'exit-code'.
```

Teach `203/EXEC` by name: systemd could not execute the file at all.
Either the path is wrong or it is not executable, both of which `ls -l`
answers in one command.

Say the general rule, because it is the whole point of the clinic: a
command that prints nothing has not told you it succeeded. It has told you
nothing.

### Breakage 2: active, but nothing is there

A unit that starts the wrong program entirely:

```
[Service]
ExecStart=/bin/sleep 3600
```

```bash
sudo systemctl start webapp
systemctl is-active webapp
```

```
active
```

systemd is perfectly happy. Now ask whether anything is actually serving:

```bash
ss -tlnp | grep 8000
```

Nothing comes back. The service is running and useless.

Fix the unit to run the real thing:

```
ExecStart=/usr/bin/python3 -m http.server 8000
```

```bash
sudo systemctl daemon-reload
sudo systemctl restart webapp
ss -tlnp | grep 8000
```

```
LISTEN 0  5  0.0.0.0:8000  0.0.0.0:*  users:(("python3",pid=494,fd=3))
```

Say it plainly: "running" and "working" are different questions, and they
have different commands. This is the exact mistake they will make on day 13
with a readiness probe, and tomorrow they get the card that catches it.

### Breakage 3: the key that is too readable

With a working key already authorised, break only its permissions:

```bash
chmod 644 ~/.ssh/id_ed25519
ssh student01@localhost
```

```
@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
@         WARNING: UNPROTECTED PRIVATE KEY FILE!          @
@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
Permissions 0644 for '/home/student01/.ssh/id_ed25519' are too open.
It is required that your private key files are NOT accessible by others.
This private key will be ignored.
Load key "/home/student01/.ssh/id_ed25519": bad permissions
student01@localhost: Permission denied (publickey,password).
```

Read the banner out. This is the friendliest error message in the entire
course: it says what is wrong, which file, what the permissions are, what
they should be, and what it did about it.

```bash
chmod 600 ~/.ssh/id_ed25519
ssh student01@localhost
```

Connect the two days: yesterday `600` was an abstract number. Today ssh
refuses to work without it.

---

## 20 min: Homework brief and questions

Homework is the `greeting` service, and step 3 is the point of it: break
`ExecStart` on purpose, start it, and bring the error message. Tell them
explicitly that breaking it is the assignment, not a mistake.

Point forward: tomorrow is the day they learn why a thing that is running
still cannot be reached, which is breakage 2 turned into a whole session.
