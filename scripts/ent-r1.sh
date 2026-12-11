#!/bin/sh
# ent-r1 : routeur de bordure (CPE) de l'Entreprise 4
# Les IP et la route par défaut sont dans configs/ent-r1/frr.conf (FRR).
# Ce script fait ce que FRR ne sait pas faire : NAT et publication du serveur web.

sysctl -w net.ipv4.ip_forward=1 >/dev/null

# Le trafic doit sortir par le FAI (r2), pas par le réseau de management de Docker.
# Une fois la route de eth0 supprimée, zebra installe la route statique vers 120.0.65.1.
ip route del default dev eth0 2>/dev/null

# NAT : le LAN privé sort avec l'adresse publique 120.0.65.2
iptables -t nat -C POSTROUTING -s 192.168.10.0/24 -o eth1 -j MASQUERADE 2>/dev/null ||
  iptables -t nat -A POSTROUTING -s 192.168.10.0/24 -o eth1 -j MASQUERADE

# Publication du serveur web interne : www.entreprise4.fr -> 120.0.65.2:80 -> ent-srv
iptables -t nat -C PREROUTING -i eth1 -p tcp --dport 80 -j DNAT --to-destination 192.168.10.10:80 2>/dev/null ||
  iptables -t nat -A PREROUTING -i eth1 -p tcp --dport 80 -j DNAT --to-destination 192.168.10.10:80
