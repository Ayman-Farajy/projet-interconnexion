#!/bin/sh
# box-c4 : box du particulier C4 (routeur domestique)
# Les IP et la route par défaut sont dans configs/box-c4/frr.conf (FRR).
# Ce script ajoute le NAT et le serveur DHCP (accès "sans configuration").

# 1) dnsmasq (téléchargé via eth0 = management, AVANT de couper sa route)
apk add --no-cache dnsmasq >/dev/null 2>&1 || echo "[box-c4] apk add dnsmasq a échoué"
sysctl -w net.ipv4.ip_forward=1 >/dev/null

# 2) Sortie Internet par le FAI (r3) : zebra installe alors la route statique vers 120.0.67.1
ip route del default dev eth0 2>/dev/null

# 3) NAT du réseau domestique
iptables -t nat -C POSTROUTING -s 192.168.20.0/24 -o eth1 -j MASQUERADE 2>/dev/null ||
  iptables -t nat -A POSTROUTING -s 192.168.20.0/24 -o eth1 -j MASQUERADE

# 4) Serveur DHCP sur le LAN (attend que eth2 ait son IP, posée par FRR)
for i in $(seq 1 20); do
  ip -4 addr show dev eth2 | grep -q "192.168.20.1/" && break
  sleep 1
done
pkill dnsmasq 2>/dev/null
dnsmasq --conf-file=/etc/dnsmasq-box.conf
