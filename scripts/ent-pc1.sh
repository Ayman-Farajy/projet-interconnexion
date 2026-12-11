#!/bin/sh
# ent-pc1 : PC employé de l'Entreprise 4
ip addr replace 192.168.10.20/24 dev eth1
ip link set eth1 up
ip route replace default via 192.168.10.1 dev eth1
echo "nameserver 120.0.64.14" > /etc/resolv.conf
