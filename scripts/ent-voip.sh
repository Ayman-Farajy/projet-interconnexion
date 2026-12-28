#!/bin/sh
# ent-voip : serveur téléphonique de l'Entreprise 4 (Asterisk), dans le LAN
# Comptes : services/asterisk/pjsip.conf   Numéros : services/asterisk/extensions.conf

# Adresse fixe, car les téléphones doivent toujours trouver le serveur
ip addr replace 192.168.10.30/24 dev eth1
ip link set eth1 up
ip route replace default via 192.168.10.1 dev eth1
echo "nameserver 192.168.10.10" > /etc/resolv.conf

cp /asterisk/*.conf /etc/asterisk/
asterisk >/dev/null 2>&1
