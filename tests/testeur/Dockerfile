# SPDX-License-Identifier: Apache-2.0
# Client de test : ouvre de vraies sessions Bureau à distance (xfreerdp dans un écran virtuel)
# et prend des captures d'écran des sessions et du tableau de bord.
FROM debian:bookworm-slim
ARG VERSION=1.0.1
LABEL org.opencontainers.image.title="maransafe-testeur" \
      org.opencontainers.image.description="MaranSafe - client de test RDP et captures d'ecran" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.authors="AbdERRAHMAN EL HAJJAJI" \
      org.opencontainers.image.source="https://github.com/elhajjaji/maransafe" \
      org.opencontainers.image.url="https://github.com/elhajjaji/maransafe"
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        xvfb freerdp2-x11 xdotool imagemagick chromium fonts-dejavu fonts-noto-color-emoji procps ca-certificates \
    && rm -rf /var/lib/apt/lists/*
CMD ["sleep", "infinity"]
