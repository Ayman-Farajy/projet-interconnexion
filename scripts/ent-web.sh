#!/bin/sh
# ent-web : serveur web public de l'Entreprise 4, dans la DMZ
# (Nginx déjà lancé par l'image multitool)
ip addr replace 192.168.30.10/24 dev eth1
ip link set eth1 up
ip route replace default via 192.168.30.1 dev eth1
echo "Site public Entreprise 4 - ent-web (DMZ, 192.168.30.10)" > /usr/share/nginx/html/index.html
