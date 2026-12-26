# The days 1 and 2 practical. Ubuntu 24.04, same as the server the course
# runs on, so every command the students were taught behaves the same way.
FROM ubuntu:24.04

# tree is deliberately absent: installing it is one of the tasks.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      sudo procps nano ca-certificates diffutils mawk \
 && rm -rf /var/lib/apt/lists/*

COPY exam /opt/exam
RUN chmod +x /opt/exam/entrypoint.sh /opt/exam/reseed.sh /opt/exam/bin/*

ENV STUDENT=student01
ENV EXAM_MODE=test

ENTRYPOINT ["/opt/exam/entrypoint.sh"]
