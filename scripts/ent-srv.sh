#!/bin/sh
# ent-srv : serveur interne de l'Entreprise 4 (LAN) : DNS de l'entreprise + intranet
# L'intranet est servi par Nginx, déjà lancé par l'image multitool.

# 1) dnsmasq (téléchargé via eth0 = management, AVANT de changer la route par défaut)
apk add --no-cache dnsmasq >/dev/null 2>&1 || echo "[ent-srv] apk add dnsmasq a échoué"

# 2) Adressage : fixe, car c'est l'adresse du DNS donnée aux postes par le DHCP
ip addr replace 192.168.10.10/24 dev eth1
ip link set eth1 up
ip route replace default via 192.168.10.1 dev eth1
echo "nameserver 192.168.10.10" > /etc/resolv.conf

# 3) Page de l'intranet
echo "Intranet Entreprise 4 - ent-srv (192.168.10.10)" > /usr/share/nginx/html/index.html

# 4) DNS de l'entreprise (journal : /var/log/dnsmasq.log)
pkill dnsmasq 2>/dev/null
dnsmasq --conf-file=/etc/dnsmasq-ent.conf
