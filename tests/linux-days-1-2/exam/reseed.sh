#!/usr/bin/env bash
# Root-side half of the reset command.
set -e
. /opt/exam/tasks.sh
exam_seed "$1" "$2"
