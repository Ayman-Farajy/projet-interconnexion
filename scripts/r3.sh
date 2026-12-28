#!/bin/sh
# r3 : routeur d'accès des particuliers
# Les IP et OSPF sont dans configs/r3/frr.conf (FRR).
# Ce script ajoute le serveur DHCP qui donne son adresse publique à la box.

apk add --no-cache dnsmasq >/dev/null 2>&1 || echo "[r3] apk add dnsmasq a échoué"

# Attend que eth3 ait son IP, posée par FRR (jusqu'à ~1 min si FRR se relance)
for i in $(seq 1 90); do
  ip -4 addr show dev eth3 | grep -q "120.0.67.1/" && break
  sleep 1
done
pkill dnsmasq 2>/dev/null
dnsmasq --conf-file=/etc/dnsmasq-r3.conf
