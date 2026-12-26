# The days 7 and 8 practical. This image marks the real Docker on the
# candidate's laptop, so it carries only a docker client, curl and bash.
FROM alpine:3.21

RUN apk add --no-cache bash curl docker-cli coreutils

COPY exam /opt/exam
RUN chmod +x /opt/exam/entrypoint.sh /opt/exam/bin/*

ENV STUDENT=student01
ENV EXAM_MODE=test

ENTRYPOINT ["/opt/exam/entrypoint.sh"]
CMD ["tasks"]
