#!/bin/sh
# ent-srv : serveur interne de l'Entreprise 4 (Nginx déjà lancé par l'image multitool)
ip addr replace 192.168.10.10/24 dev eth1
ip link set eth1 up
ip route replace default via 192.168.10.1 dev eth1
echo "nameserver 120.0.64.14" > /etc/resolv.conf
echo "Intranet Entreprise 4 - ent-srv (192.168.10.10)" > /usr/share/nginx/html/index.html
