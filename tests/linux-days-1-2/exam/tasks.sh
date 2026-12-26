#!/usr/bin/env bash
# Day 1 and 2 tasks: the shell, paths, files, permissions, users, processes.
# Every check reads real state. Nothing here looks at your shell history, so
# it does not matter which way you got there.

EXAM_TITLE="DevOps batch: days 1 and 2 (Linux) practical"
TASK_IDS="1 2 3 4 5 6 7 8 9 10 11 12"
PASS_MARK=9

# --- Day 1: the shell, paths and files ------------------------------------

t1_title="Make a notes directory"
t1_prompt="In your home directory, make a directory called notes."
t1_hint="Day 1 part 3. One command, then the name."
t1_solution='mkdir ~/notes'
t1_check() {
  [ -d "$HOME/notes" ] || { echo "no directory at $HOME/notes"; return 1; }
}

t2_title="Write two lines into a file"
t2_prompt="Create notes/first.txt whose first line is exactly 'hello from day 1' and whose second line is exactly 'second line'."
t2_hint="echo prints. > sends that print into a file and replaces it. >> adds to the end."
t2_solution='echo "hello from day 1" > ~/notes/first.txt
echo "second line" >> ~/notes/first.txt'
t2_check() {
  local f="$HOME/notes/first.txt" l1 l2
  [ -f "$f" ] || { echo "no file at $f"; return 1; }
  l1="$(sed -n 1p "$f")"
  l2="$(sed -n 2p "$f")"
  [ "$l1" = "hello from day 1" ] || { echo "line 1 is '$l1', expected 'hello from day 1'"; return 1; }
  [ "$l2" = "second line" ] || { echo "line 2 is '$l2', expected 'second line'"; return 1; }
}

t3_title="Copy a file, then rename the copy"
t3_prompt="Copy inbox/report.txt to inbox/backup.txt, then rename backup.txt to report-copy.txt. When you are done there must be no backup.txt left."
t3_hint="cp copies and leaves the original. mv moves, which is also how you rename."
t3_solution='cp ~/inbox/report.txt ~/inbox/backup.txt
mv ~/inbox/backup.txt ~/inbox/report-copy.txt'
t3_check() {
  local a="$HOME/inbox/report.txt" b="$HOME/inbox/report-copy.txt"
  [ -f "$b" ] || { echo "no file at $b"; return 1; }
  [ -f "$a" ] || { echo "$a is gone; cp copies, it does not move"; return 1; }
  cmp -s "$a" "$b" || { echo "report-copy.txt does not match report.txt"; return 1; }
  [ -e "$HOME/inbox/backup.txt" ] && { echo "backup.txt is still there; mv should have renamed it"; return 1; }
  return 0
}

t4_title="Delete one file and only that file"
t4_prompt="Delete inbox/delete-me.txt. Everything else in inbox must survive."
t4_hint="rm, and read the name twice before you press Enter. There is no undo."
t4_solution='rm ~/inbox/delete-me.txt'
t4_check() {
  [ -e "$HOME/inbox/delete-me.txt" ] && { echo "delete-me.txt is still there"; return 1; }
  [ -f "$HOME/inbox/report.txt" ] || { echo "report.txt is gone too; you deleted more than you were asked to"; return 1; }
  return 0
}

t5_title="Add a third line to first.txt"
t5_prompt="Give notes/first.txt a third line, in your own words. The first two lines must stay as they are."
t5_hint="Either >> or nano. If you use nano, Ctrl+O writes and Ctrl+X exits."
t5_solution='echo "a third line of my own" >> ~/notes/first.txt'
t5_check() {
  local f="$HOME/notes/first.txt" n l3
  [ -f "$f" ] || { echo "no file at $f"; return 1; }
  n="$(awk 'END {print NR}' "$f")"
  [ "$n" -ge 3 ] || { echo "first.txt has $n lines, expected 3"; return 1; }
  l3="$(sed -n 3p "$f")"
  [ -n "$l3" ] || { echo "line 3 is empty"; return 1; }
  [ "$l3" != "hello from day 1" ] && [ "$l3" != "second line" ] || { echo "line 3 just repeats one of the first two"; return 1; }
  return 0
}

t6_title="Build a path three levels deep"
t6_prompt="Create projects/batch-1/day-1 in your home directory, and put a file with your name in it inside the deepest directory."
t6_hint="mkdir -p makes every missing directory on the way. Day 1's stretch task."
t6_solution='mkdir -p ~/projects/batch-1/day-1
echo "$USER" > ~/projects/batch-1/day-1/name.txt'
t6_check() {
  local d="$HOME/projects/batch-1/day-1" f found=0
  [ -d "$d" ] || { echo "no directory at $d"; return 1; }
  for f in "$d"/*; do
    [ -f "$f" ] && [ -s "$f" ] && found=1
  done
  [ "$found" = 1 ] || { echo "$d has no file with anything in it"; return 1; }
}

# --- Day 2: permissions, users and processes ------------------------------

t7_title="Lock a file down to yourself"
t7_prompt="Set notes/first.txt so that only its owner can read and write it, and nobody else can do anything."
t7_hint="Three digits: owner, group, others. 4 is read, 2 is write, 1 is execute."
t7_solution='chmod 600 ~/notes/first.txt'
t7_check() {
  local f="$HOME/notes/first.txt" m
  [ -f "$f" ] || { echo "no file at $f"; return 1; }
  m="$(stat -c %a "$f")"
  [ "$m" = "600" ] || { echo "first.txt is $m, expected 600"; return 1; }
}

t8_title="Make a file public to read, private to change"
t8_prompt="Set public.txt in your home directory so that everyone can read it and only you can change it."
t8_hint="Same three digits. Read and write for you, read for the other two."
t8_solution='chmod 644 ~/public.txt'
t8_check() {
  local f="$HOME/public.txt" m
  [ -f "$f" ] || { echo "no file at $f"; return 1; }
  m="$(stat -c %a "$f")"
  [ "$m" = "644" ] || { echo "public.txt is $m, expected 644"; return 1; }
}

t9_title="Write a script and make it run"
t9_prompt="Create scripts/status.sh that runs date and whoami, make it executable, and check it runs from its absolute path."
t9_hint="Two command names in a file, then chmod +x. Day 2's stretch task."
t9_solution='mkdir -p ~/scripts
printf "date\nwhoami\n" > ~/scripts/status.sh
chmod +x ~/scripts/status.sh'
t9_check() {
  local f="$HOME/scripts/status.sh" out
  [ -f "$f" ] || { echo "no file at $f"; return 1; }
  [ -x "$f" ] || { echo "status.sh is not executable; chmod +x it"; return 1; }
  grep -q 'whoami' "$f" || { echo "status.sh never runs whoami"; return 1; }
  grep -q 'date' "$f" || { echo "status.sh never runs date"; return 1; }
  out="$("$f" 2>&1)" || { echo "running status.sh failed: $out"; return 1; }
  case "$out" in
    *"$(whoami)"*) return 0 ;;
    *) echo "status.sh ran but never printed your username"; return 1 ;;
  esac
}

t10_title="Take back a file root owns"
t10_prompt="locked/root-owned.txt belongs to root. Make yourself its owner, so you can write to it again."
t10_hint="You cannot change ownership as yourself. There is one word that lends you the rights, and day 2 part 5 is about knowing why you need it."
t10_solution='sudo chown "$USER" ~/locked/root-owned.txt'
t10_check() {
  local f="$HOME/locked/root-owned.txt" o
  [ -f "$f" ] || { echo "no file at $f"; return 1; }
  o="$(stat -c %U "$f")"
  [ "$o" = "$(whoami)" ] || { echo "root-owned.txt still belongs to $o"; return 1; }
}

t11_title="Install a package"
t11_prompt="Install the tree package, and prove it by running tree on your home directory."
t11_hint="Refresh the list of available software first, or the install says it cannot find the package."
t11_solution='sudo apt update
sudo apt install -y tree'
t11_check() {
  command -v tree >/dev/null 2>&1 || { echo "tree is not installed"; return 1; }
  tree "$HOME" >/dev/null 2>&1 || { echo "tree is installed but will not run"; return 1; }
}

t12_title="Find a running process and stop it"
t12_prompt="A sleep process was already running when you arrived. Find it and stop it."
t12_hint="ps aux lists what is running. The number you want is the PID. Then one more command takes it."
t12_solution='ps aux | grep sleep
kill 34          # the PID from your own screen, not this one'
t12_check() {
  # Anchored, so this can only ever match the seeded process itself and
  # never a shell that happens to have the words in its command line.
  if pgrep -f '^sleep 9999$' >/dev/null 2>&1; then
    echo "the sleep process is still running"
    return 1
  fi
  return 0
}

# --- Seeding --------------------------------------------------------------
# Run as root. Rebuilds the starting world and wipes anything the candidate
# has done, which is what the reset command is for.

exam_seed() {
  local who="$1" home="$2"

  rm -rf "$home/notes" "$home/projects" "$home/scripts" \
         "$home/inbox" "$home/locked" "$home/public.txt"

  mkdir -p "$home/inbox" "$home/locked"

  echo "temporary" > "$home/inbox/delete-me.txt"
  printf 'first line of the report\nsecond line of the report\nthird line of the report\n' \
    > "$home/inbox/report.txt"

  echo "anyone may read this" > "$home/public.txt"
  chmod 600 "$home/public.txt"

  echo "root put this here" > "$home/locked/root-owned.txt"
  chown root:root "$home/locked/root-owned.txt"
  chmod 644 "$home/locked/root-owned.txt"

  chown -R "$who:$who" "$home/inbox" "$home/public.txt"
  chown "$who:$who" "$home/locked"

  pkill -f '^sleep 9999$' 2>/dev/null || true
  # setpriv execs straight into sleep, so exactly one process matches
  # "sleep 9999" and it belongs to the candidate. Going through su would
  # leave a second, root-owned match, and their kill would be refused.
  setsid setpriv --reuid="$who" --regid="$who" --clear-groups \
    sleep 9999 </dev/null >/dev/null 2>&1 &
}
