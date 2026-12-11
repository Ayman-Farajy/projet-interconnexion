#!/bin/sh
# isp-dns : serveur DNS de l'opérateur AS 4 (relié à r1)

# 1) dnsmasq (téléchargé via eth0 = management, AVANT de changer la route par défaut)
apk add --no-cache dnsmasq >/dev/null 2>&1 || echo "[isp-dns] apk add dnsmasq a échoué"

# 2) Adressage
ip addr replace 120.0.64.14/30 dev eth1
ip link set eth1 up
ip route replace default via 120.0.64.13 dev eth1

# 3) Service DNS (journal : /var/log/dnsmasq.log)
pkill dnsmasq 2>/dev/null
dnsmasq --conf-file=/etc/dnsmasq-as4.conf
