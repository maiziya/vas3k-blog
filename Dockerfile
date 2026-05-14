FROM ubuntu:24.04

ENV POETRY_VIRTUALENVS_CREATE=false
ENV PIP_DISABLE_PIP_VERSION_CHECK=true
ENV DEBIAN_FRONTEND=noninteractive
ENV PIP_BREAK_SYSTEM_PACKAGES=1

# Built-in PostgreSQL connection (used when no external DB is specified)
ENV POSTGRES_HOST=127.0.0.1
ENV POSTGRES_PORT=5432
ENV POSTGRES_DB=vas3k_blog
ENV POSTGRES_USER=postgres
ENV POSTGRES_PASSWORD=blog2pass

RUN apt-get update \
    && apt-get install --no-install-recommends -yq \
      build-essential \
      python3 \
      python3-dev \
      python3-pip \
      libpq-dev \
      make \
      postgresql \
      sudo \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY . /app

RUN pip3 install poetry --break-system-packages
RUN poetry install --no-interaction --no-ansi

# Write startup script
RUN echo '#!/bin/bash' > /start.sh && \
    echo 'set -e' >> /start.sh && \
    echo 'service postgresql start' >> /start.sh && \
    echo "sudo -u postgres psql -c \"ALTER USER postgres WITH PASSWORD 'blog2pass';\"" >> /start.sh && \
    echo 'sudo -u postgres createdb vas3k_blog 2>/dev/null || true' >> /start.sh && \
    echo 'cd /app && poetry run python3 manage.py migrate' >> /start.sh && \
    echo 'cp -r /app/frontend/static /tmp/' >> /start.sh && \
    echo 'exec poetry run gunicorn vas3k_blog.asgi:application -w 5 -k uvicorn.workers.UvicornWorker --bind=0.0.0.0:9898 --capture-output --log-level debug --access-logfile - --error-logfile -' >> /start.sh && \
    chmod +x /start.sh

EXPOSE 9898

CMD ["/start.sh"]
