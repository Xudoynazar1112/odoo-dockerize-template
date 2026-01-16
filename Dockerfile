FROM python:3.12-slim

ENV LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# System deps
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    gcc g++ \
    libpq-dev \
    libxml2-dev \
    libxslt1-dev \
    libldap2-dev \
    libsasl2-dev \
    libjpeg-dev \
    zlib1g-dev \
    libffi-dev \
    libssl-dev \
    liblcms2-dev \
    nodejs \
    npm \
    git \
    curl \
    wget \
    fontconfig \
    xfonts-75dpi \
    xfonts-base \
    postgresql-client \
    ca-certificates \
    pkg-config \
    libcairo2-dev \
    build-essential \
    python3-dev \
    && rm -rf /var/lib/apt/lists/*

# Odoo user
RUN useradd -m -d /opt/odoo -U -r -s /bin/bash odoo

WORKDIR /opt/odoo

# Source codes
COPY --chown=odoo:odoo odoo ./odoo
COPY --chown=odoo:odoo enterprise ./enterprise
COPY --chown=odoo:odoo custom ./custom

# Python venv
RUN python3 -m venv /opt/odoo/venv
ENV PATH="/opt/odoo/venv/bin:$PATH"

# Python deps
RUN pip install --upgrade pip setuptools wheel \
    && pip install -r odoo/requirements.txt \
    && pip install pgvector pycairo

# Odoo data
RUN mkdir -p /var/lib/odoo \
    && chown -R odoo:odoo /var/lib/odoo

USER odoo

CMD ["python", "/opt/odoo/odoo/odoo-bin", "-c", "/etc/odoo/odoo.conf"]

