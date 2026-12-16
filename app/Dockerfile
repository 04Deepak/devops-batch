# Two stages. The first installs the dependencies; the second copies only
# the result, so the finished image carries no build tools and no pip cache.
FROM python:3.12-slim AS builder

WORKDIR /app

# Dependencies are copied on their own, before the application code, so that
# editing app.py does not invalidate this layer and reinstall everything.
COPY requirements.txt .
RUN python -m venv /venv && /venv/bin/pip install --no-cache-dir -r requirements.txt


FROM python:3.12-slim

# A container that does not need to be root should not be root.
RUN useradd --create-home --shell /bin/bash notes

WORKDIR /app
COPY --from=builder /venv /venv
COPY app.py .

USER notes
ENV PATH="/venv/bin:$PATH"
ENV PORT=8080
EXPOSE 8080

CMD ["python", "app.py"]
