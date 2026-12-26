#!/usr/bin/env bash
# The reference answer to all twelve tasks, run as the candidate.
# It is NOT baked into the image: it is mounted in when the instructor
# verifies the exam, so a candidate with sudo cannot read it.
set -e

mkdir ~/notes

echo "hello from day 1" > ~/notes/first.txt
echo "second line" >> ~/notes/first.txt

cp ~/inbox/report.txt ~/inbox/backup.txt
mv ~/inbox/backup.txt ~/inbox/report-copy.txt

rm ~/inbox/delete-me.txt

echo "a third line of my own" >> ~/notes/first.txt

mkdir -p ~/projects/batch-1/day-1
echo "$USER" > ~/projects/batch-1/day-1/name.txt

chmod 600 ~/notes/first.txt

chmod 644 ~/public.txt

mkdir -p ~/scripts
printf 'date\nwhoami\n' > ~/scripts/status.sh
chmod +x ~/scripts/status.sh

sudo chown "$USER" ~/locked/root-owned.txt

sudo apt-get update -qq
sudo apt-get install -y -qq tree

kill "$(pgrep -f '^sleep 9999$' | head -1)"

echo "solved"
