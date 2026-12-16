# Day 4 Lab: Networking, and why you cannot reach it

Yesterday you made a service that was running and useless. Today you learn
the six questions that find out why, in order, every time. You will use
them on days 9, 11 and 13 without changing a word.

---

## Part 1: Where am I on the network

```bash
ip a
```

```
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
       valid_lft forever preferred_lft forever
2: eth0@if42: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc noqueue state UP group default
    link/ether 00:16:3e:aa:bb:cc brd ff:ff:ff:ff:ff:ff
    inet 10.0.1.57/24 brd 10.0.1.255 scope global eth0
       valid_lft forever preferred_lft forever
```

You will also see `inet6` lines; ignore them today. Your addresses will
differ. Two interfaces matter:

- `lo` is loopback, always `127.0.0.1`. It is the machine talking to
  itself, and it never leaves the machine.
- `eth0` is the real network card, with the address other machines use to
  reach you.

That difference is the cause of a quarter of the bugs in the rest of this
course. A service bound to `127.0.0.1` cannot be reached by anyone else, no
matter how right everything else is.

---

## Part 2: What is a port

An address gets you to the machine. A port gets you to the program on it.
Start something that listens, using yesterday's service:

```bash
sudo systemctl start webapp
```

If you do not have `webapp` from yesterday, run this instead, and leave it
running in this terminal:

```bash
python3 -m http.server 8000
```

Now, in another terminal, ask what is listening:

```bash
ss -tlnp
```

```
State   Recv-Q  Send-Q   Local Address:Port   Peer Address:Port  Process
LISTEN  0       5              0.0.0.0:8000        0.0.0.0:*      users:(("python3",pid=494,fd=3))
LISTEN  0       4096           0.0.0.0:22          0.0.0.0:*
```

Read the flags once and remember them: `-t` TCP, `-l` only things
listening, `-n` numbers instead of names, `-p` which process. `ss -tlnp` is
one of the half-dozen commands you will type for the rest of your career.

The column that matters is `Local Address:Port`:

- `0.0.0.0:8000` means every interface. Anyone who can reach this machine
  can reach the port.
- `127.0.0.1:8000` would mean loopback only. Nobody outside can, ever.

---

## Part 3: Talking to it

```bash
curl http://localhost:8000
```

```
<!DOCTYPE HTML>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Directory listing for /</title>
...
```

That is the page, as text. Ask for only the status line instead:

```bash
curl -I http://localhost:8000
```

```
HTTP/1.0 200 OK
Server: SimpleHTTP/0.6 Python/3.12.3
Date: Tue, 15 Dec 2026 07:26:47 GMT
Content-type: text/html; charset=utf-8
```

`200` means it worked. Now ask for something that is not there:

```bash
curl -I http://localhost:8000/nothing-here
```

```
HTTP/1.0 404 File not found
```

`404` came from the server, which means you reached it. An error from the
server is proof the network worked. That distinction matters in a minute.

---

## Part 4: The two failures that look the same

Ask for a port where nothing is listening:

```bash
curl http://localhost:9999
```

```
curl: (7) Failed to connect to localhost port 9999 after 0 ms: Couldn't connect to server
```

Now ask for an address that will not answer at all:

```bash
curl --max-time 5 http://10.255.255.1
```

```
curl: (28) Connection timed out after 5007 milliseconds
```

The millisecond count will not match; the `(28)` and the word `timed out`
are what you are reading for. Learn these two by heart, because they mean opposite things:

| What you see | What it means | Where to look |
|---|---|---|
| **Connection refused** | You reached the machine. Nothing is listening on that port. | The service. Is it running? Is it on that port? |
| **Timed out** | Nothing answered at all. | The network. Firewall, wrong address, wrong network. |

A refusal is a reply. A timeout is silence.

---

## Part 5: Names

Machines have numbers; humans use names. Something has to translate.

```bash
getent hosts github.com
```

```
135.235.149.144 github.com
```

More detail, and the tool you will see in every tutorial:

```bash
dig +short github.com
```

```
135.235.149.144
```

Your address will be a different one, and so will your neighbour's. Big
sites answer with whichever server is nearest you, so a name does not map to
one fixed number.

Ask for a name that does not exist:

```bash
dig +short nosuchname.invalid
```

Nothing comes back at all. An empty answer means the name does not resolve.

Your machine checks a file before it asks anything on the network:

```bash
cat /etc/hosts
```

```
127.0.0.1       localhost
::1             localhost ip6-localhost ip6-loopback
ff02::1         ip6-allnodes
ff02::2         ip6-allrouters
10.0.1.57       devops-box
```

The `::1` and `ff02::` lines are the IPv6 equivalents and ship with every
machine. The first and last lines are the ones to read.

This is why `localhost` works with no network at all. You can add your own
entries here, and on day 13 you will, to reach your own cluster by a name.

The test that separates a name problem from everything else: try the number.

```bash
curl -I http://127.0.0.1:8000
```

If the number works and the name does not, you have a DNS problem and
nothing else is wrong.

---

## Part 6: Firewalls

A firewall decides which ports the outside world may reach, regardless of
what is listening.

```bash
sudo ufw status
```

```
Status: inactive
```

Inactive means it is allowing everything; the firewall is not your problem
today. If it ever says `active`, this is how you read it:

```
Status: active

To                         Action      From
--                         ------      ----
22/tcp                     ALLOW       Anywhere
8000/tcp                   DENY        Anywhere
```

A port that is `DENY` here gives you a **timeout** from outside, while
`ss -tlnp` on the machine itself still shows it listening and
`curl localhost` still works. That combination, works locally and times out
remotely, is a firewall until proven otherwise.

Do not enable ufw on your container today. If you lock out port 22 you lock
out yourself, and that is a rebuild.

---

## The card

Cut this out, photograph it, write it on your hand. When something cannot
be reached, go in this order and stop at the first question that fails.

```
1. Is the process running?        systemctl is-active NAME   or  ps aux | grep NAME
2. Is it listening on the port?   ss -tlnp | grep PORT
3. On the right address?          0.0.0.0 = anyone, 127.0.0.1 = this machine only
4. Can I reach it locally?        curl -I http://127.0.0.1:PORT
5. Can I reach it from outside?   curl -I http://HOST:PORT     refused = service, timeout = network
6. Does the name resolve?         dig +short HOST   then retry step 5 with the number
```

Six questions. Most problems die at question 1 or 2. Nobody who skips to
question 5 first ever finds it faster.

---

## Stretch task

Serve a file on a port of your own choosing, and have a classmate reach it
from their container.

1. Make a directory with one file in it that has your name in it.
2. Serve that directory on a port between 8100 and 8200.
3. Confirm with `ss -tlnp` that it is on `0.0.0.0`, not `127.0.0.1`.
4. Give a classmate your address and port. They run `curl`.
5. If it does not work, walk the card out loud together. Do not guess.

Then do it again, bound to `127.0.0.1` on purpose, and watch their `curl`
fail while yours still works:

```bash
python3 -m http.server 8101 --bind 127.0.0.1
```

Which question on the card catches that one?

---

## Catch-up block

Missed today? This leaves you with something listening and the tools
installed.

```bash
sudo apt update
sudo apt install -y iproute2 curl dnsutils
mkdir -p ~/site
echo "hello from $(whoami)" > ~/site/index.html
cd ~/site
nohup python3 -m http.server 8000 > ~/site/server.log 2>&1 &
sleep 1
ss -tlnp | grep 8000
curl -I http://127.0.0.1:8000
```

You should see one `LISTEN` line and `HTTP/1.0 200 OK`. Then work the card
from top to bottom against your own server before the next session.

---

## Reset block

```bash
pkill -f "http.server" 2>/dev/null
sudo systemctl stop webapp 2>/dev/null
ss -tlnp | grep -E "8000|8100" || echo "nothing listening, clean"
```

```
nothing listening, clean
```

If you enabled ufw and locked yourself out, you cannot fix that from
inside. Tell the instructor; it is a rebuild, and it is why the lab told you
not to.

---

## If you see this error, do this

```
curl: (7) Failed to connect to localhost port 8000 after 0 ms: Couldn't connect to server
```
Nothing is listening on that port. Card question 1 and 2: is the process
running, and is it on the port you think?

```
curl: (28) Connection timed out after 5001 milliseconds
```
Nothing answered. Card question 5 and 6: wrong address, or something is
blocking it. Try the IP address instead of the name.

```
curl: (6) Could not resolve host: devops-box
```
The name does not resolve. Card question 6. Use the IP address to confirm
everything else works.

```
bash: ss: command not found
```
`sudo apt install -y iproute2`. You will use `ss` every day from here.

```
OSError: [Errno 98] Address already in use
```
Something is already on that port, probably a server you started earlier
and forgot. `ss -tlnp | grep PORT` tells you which process; kill it or pick
another port.

---

## Homework

1. Start a server on port 8200 serving a directory with your name in a
   file. Confirm with `ss -tlnp` that it is listening on `0.0.0.0`.
2. Reach it with `curl` three ways: by `localhost`, by `127.0.0.1`, and by
   your `eth0` address from `ip a`. All three should work.
3. Stop the server. Run the same three `curl` commands again and write down
   the exact error.
4. Start it again bound to `127.0.0.1` only. Try the `eth0` address.
   Write down which card question explains the result.
5. Bring your answers to question 3 and 4 to the next session.

Question 4 is the one that matters. Everything after day 7 is programs
talking to each other across a network, and this is the mistake that breaks
it.
