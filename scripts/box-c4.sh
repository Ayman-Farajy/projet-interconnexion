#!/bin/sh
# box-c4 : box du particulier C4 (routeur domestique)
# L'IP du LAN est dans configs/box-c4/frr.conf (FRR).
# L'IP publique (eth1) et la route par défaut viennent du DHCP de r3.

# 1) dnsmasq (téléchargé via eth0 = management, AVANT de couper sa route)
apk add --no-cache dnsmasq >/dev/null 2>&1 || echo "[box-c4] apk add dnsmasq a échoué"
sysctl -w net.ipv4.ip_forward=1 >/dev/null

# 2) Côté opérateur : client DHCP sur eth1 (journal : /var/log/udhcpc.log)
cp /udhcpc.sh /etc/udhcpc-script && chmod +x /etc/udhcpc-script
ip route del default dev eth0 2>/dev/null
pkill udhcpc 2>/dev/null
udhcpc -i eth1 -s /etc/udhcpc-script -b -t 10 -T 3 -A 5 >/var/log/udhcpc.log 2>&1

# 3) NAT du réseau domestique
iptables -t nat -C POSTROUTING -s 192.168.20.0/24 -o eth1 -j MASQUERADE 2>/dev/null ||
  iptables -t nat -A POSTROUTING -s 192.168.20.0/24 -o eth1 -j MASQUERADE

# 4) Serveur DHCP sur le LAN (attend que eth2 ait son IP, posée par FRR)
for i in $(seq 1 90); do
  ip -4 addr show dev eth2 | grep -q "192.168.20.1/" && break
  sleep 1
done
pkill dnsmasq 2>/dev/null
dnsmasq --conf-file=/etc/dnsmasq-box.conf
