# Image des machines de téléphonie : ent-voip (Asterisk), ent-tel1 et pc-c4 (baresip).
# À construire une fois : docker build -t as4-voip images/voip
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8

# Serveur, téléphone, client VPN, client DHCP et outils de diagnostic
RUN apt-get update && apt-get install -y --no-install-recommends \
      asterisk baresip-core espeak-ng sox \
      wireguard-tools wireguard-go udhcpc \
      iproute2 iputils-ping traceroute tcpdump procps curl dnsutils netcat-openbsd \
  && rm -rf /var/lib/apt/lists/*

# Messages joués par les téléphones (les conteneurs n'ont pas de micro)
RUN mkdir -p /sons && for t in "100:Bonjour, ici le téléphone du bureau, numéro cent." \
      "101:Bonjour, ici le télétravailleur, numéro cent un."; do \
      espeak-ng -v fr -s 140 -w /tmp/v.wav "${t#*:}" && \
      sox /tmp/v.wav -r 8000 -c 1 -b 16 "/sons/${t%%:*}.wav" pad 0 1 repeat 20; \
    done && rm /tmp/v.wav

CMD ["sleep", "infinity"]
