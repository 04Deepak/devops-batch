# Day 4 Session: Networking, and why you cannot reach it

**Student handout:** `lab.md` in this directory.

The deliverable of this session is not a topic. It is the card at the
bottom of `lab.md`: six questions, in order. Days 9, 11 and 13 all come
back to it unchanged. If the room leaves able to recite it and nothing
else, the session worked.

---

## Before the room arrives

- [ ] `iproute2`, `curl` and `dnsutils` installed in the image. Verified
      that a plain Ubuntu base has none of them, and `apt install` fifteen
      times during the lab is the CPU pinch the design warns about.
- [ ] The containers can reach the outside network, or Part 5 has no
      names to resolve.
- [ ] Students can reach each other's containers. The stretch task and
      breakage 1 both depend on it. If they cannot, both still work
      against `127.0.0.1` versus the `eth0` address on the same machine.
- [ ] Print the card, one per student, if you can. It is the one piece of
      paper worth handing out in 15 days.

---

## 15 min: Recap

Homework was the `greeting` service with a deliberately broken
`ExecStart`. Ask two students for the error message they got. You want to
hear `203/EXEC` out loud.

Then set up today in one line: yesterday's breakage 2 was a service that
was running and still unreachable. Today is that problem, for three hours.

---

## 45 min: Concept and live demo

Build the mental model in this order, typing as you go. Do not define OSI
layers; nobody needs them today.

**An address gets you to the machine. A port gets you to the program.**

```bash
ip a
```

Point at exactly two things: `lo` at `127.0.0.1`, which never leaves the
machine, and `eth0`, which is how anyone else reaches you. Say the sentence
they will need on day 9: a program bound to `127.0.0.1` cannot be reached
from outside, no matter how correct everything else is.

```bash
ss -tlnp
```

Spell out the flags once: TCP, listening, numeric, process. Then read the
`Local Address:Port` column and the difference between `0.0.0.0:8000` and
`127.0.0.1:8000`. This single column is the answer to most of the course's
networking problems.

```bash
curl -I http://localhost:8000
curl -I http://localhost:8000/nothing-here
```

Make the point that a `404` is a success for the network: the server
answered. An error from a server proves you reached it.

Then the pair that matters most, side by side on screen:

```bash
curl http://localhost:9999
curl --max-time 5 http://10.255.255.1
```

**Refused means you reached the machine and nothing was listening. Timed
out means nothing answered at all.** Refusal is a reply; timeout is
silence. Write both on the board and leave them there for the rest of the
session.

Finish by walking the card once, top to bottom, out loud.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 6, then the card.

Pace markers:

- 20 min in, through Part 3, with something serving and `curl` working.
- 40 min in, through Part 4, with both failure messages seen with their own
  eyes.
- 60 min in, through Part 6 and into the stretch task.

Watch for:

- Students who have `curl` working and move on without ever causing a
  refusal or a timeout. Those two failures are the session. Make them do
  Part 4 even if it feels like going backwards.
- Anyone who enables ufw. Stop it. Port 22 is how they are connected.
- A student whose server is bound to `127.0.0.1` wondering why a classmate
  cannot reach it. That is the stretch task working as designed; make them
  find it on the card rather than telling them.

Fast third: the stretch task, in pairs, with the `--bind 127.0.0.1` half.
Ask them which card question catches it. The answer is question 3.

---

## 25 min: Breakage clinic

### Breakage 1: refused versus timed out

Do both, back to back, and ask the room to tell you which is which before
you say.

```bash
curl http://localhost:9999
```

```
curl: (7) Failed to connect to localhost port 9999 after 0 ms: Couldn't connect to server
```

```bash
curl --max-time 5 http://10.255.255.1
```

```
curl: (28) Connection timed out after 5007 milliseconds
```

Then the diagnosis each one points at. Refused: the machine is there, so
go to card questions 1 and 2, is the process running and is it on that
port. Timed out: nothing answered, so go to questions 5 and 6, wrong
address or something blocking the path.

Make this concrete with the firewall case, which they cannot reproduce
safely: a port that is blocked still shows up in `ss -tlnp` on the machine
and still answers `curl localhost`. Works locally, times out remotely, is a
firewall until proven otherwise.

### Breakage 2: the name is the problem, nothing else is

```bash
curl http://nosuchname.invalid
```

```
curl: (6) Could not resolve host: nosuchname.invalid
```

A third message, different from both of the first two. Nothing was tried at
all, because there was no address to try.

Then the test that isolates it. On a server you know is working:

```bash
curl -I http://devops-box:8000
curl -I http://127.0.0.1:8000
```

If the number works and the name does not, every other part of the system
is fine and the problem is DNS. Say it as a rule: when you suspect the
name, try the number. It is card question 6, and it takes four seconds.

### Breakage 3: that port is taken

Start a second server on a port that is already serving:

```bash
python3 -m http.server 8000
```

```
    self.socket.bind(self.server_address)
OSError: [Errno 98] Address already in use
```

Ask who is already on it, rather than guessing:

```bash
ss -tlnp | grep 8000
```

```
LISTEN 0 5 0.0.0.0:8000 0.0.0.0:* users:(("python3",pid=494,fd=3))
```

The PID is right there, so yesterday's `kill` finishes it. Close with the
habit: when something says a port is in use, do not change the port. Find
out what has it. On day 7 this exact error comes back as
`port is already allocated` from Docker, and the answer is the same
command.

---

## 20 min: Homework brief and questions

Homework is the same server reached three ways, then stopped, then bound to
loopback only. Question 4, where they bind to `127.0.0.1` and try the
external address, is the one that matters; everything after day 7 is
programs talking across a network and that is the mistake that breaks it.

Tell them to bring the card tomorrow. Tomorrow is git, which needs none of
it, but day 9 will.
