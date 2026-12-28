#!/bin/sh
# ent-pc1 : PC employé de l'Entreprise 4 - AUCUNE IP statique, tout vient du DHCP de ent-r1
cp /udhcpc.sh /etc/udhcpc-script && chmod +x /etc/udhcpc-script
ip route del default dev eth0 2>/dev/null
ip link set eth1 up

# Rend la main dès le bail obtenu (ou après ~30 s) et reste en arrière-plan pour
# renouveler le bail. Journal : /var/log/udhcpc.log
pkill udhcpc 2>/dev/null
udhcpc -i eth1 -s /etc/udhcpc-script -b -t 10 -T 3 -A 5 >/var/log/udhcpc.log 2>&1
