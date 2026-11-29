# SPDX-License-Identifier: Apache-2.0
# MaranSafe — espace parents en conteneur Docker (pilote bureau-enfants via docker.sock)
FROM python:3.11-slim
ARG VERSION=1.0.1
LABEL org.opencontainers.image.title="maransafe-parents" \
      org.opencontainers.image.description="MaranSafe - tableau de bord HTTPS des parents (controle parental)" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.authors="AbdERRAHMAN EL HAJJAJI" \
      org.opencontainers.image.source="https://github.com/elhajjaji/maransafe" \
      org.opencontainers.image.url="https://github.com/elhajjaji/maransafe"

RUN apt-get update && apt-get install -y --no-install-recommends \
        docker-cli openssl iproute2 ca-certificates \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY tableau.py style.py stats.py aide.py logique.py marque.py logiciels.py themes.py i18n.py ./
COPY i18n/ ./i18n/
COPY assets/ ./logo_web/

ENV MARANSAFE_DATA_DIR=/data \
    PYTHONUNBUFFERED=1

# Mentions légales dans l'image : licence Apache de MaranSafe, notice, et liste exacte des paquets tiers
# (paquet, version, paquet source, version source) pour retrouver leur code source sur snapshot.debian.org.
RUN mkdir -p /usr/share/doc/maransafe \
    && ln -sf /usr/share/common-licenses/Apache-2.0 /usr/share/doc/maransafe/LICENSE \
    && printf '%s\n' \
       'MaranSafe - Copyright 2026 AbdERRAHMAN EL HAJJAJI' \
       'MaranSafe code: Apache License 2.0 (see LICENSE in this directory).' \
       'Full notice: https://github.com/elhajjaji/maransafe/blob/main/NOTICE' \
       '' \
       'This image also contains third-party software installed unmodified from Debian,' \
       'each under its own license: see /usr/share/doc/<package>/copyright.' \
       'Exact package versions: paquets-debian.tsv (this directory). Their source code is' \
       'available from the Debian archive and https://snapshot.debian.org/ ; a written' \
       'offer for GPL/LGPL source code is given in the full NOTICE.' \
       '' \
       'The MaranSafe name and logo are not licensed under Apache 2.0 (Section 6):' \
       'forks must use a different name and logo.' \
       > /usr/share/doc/maransafe/NOTICE \
    && { printf 'package\tversion\tsource\tsource_version\n'; \
         dpkg-query -W -f='${binary:Package}\t${Version}\t${source:Package}\t${source:Version}\n' | sort; } \
       > /usr/share/doc/maransafe/paquets-debian.tsv

VOLUME ["/data"]
EXPOSE 8080

CMD ["python3", "/app/tableau.py"]
