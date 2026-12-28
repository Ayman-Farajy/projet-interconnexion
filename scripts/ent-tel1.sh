#!/bin/sh
# ent-tel1 : téléphone du bureau (numéro 100) - AUCUNE IP statique, tout vient du DHCP de ent-r1
cp /udhcpc.sh /etc/udhcpc-script && chmod +x /etc/udhcpc-script
cp /tel.sh /usr/local/bin/tel && chmod +x /usr/local/bin/tel
ip route del default dev eth0 2>/dev/null
ip link set eth1 up
pkill udhcpc 2>/dev/null
udhcpc -i eth1 -s /etc/udhcpc-script -b -t 10 -T 3 -A 5 >/var/log/udhcpc.log 2>&1

# ent-r1 peut être plus long à démarrer : le téléphone attend d'avoir son adresse
(until ip -4 addr show eth1 | grep -q inet; do sleep 1; done; tel start) >/dev/null 2>&1 &
