#!/bin/sh
# pc-c4 : PC du particulier C4 - AUCUNE IP statique, tout vient du DHCP de la box

# 1) Client WireGuard (téléchargé via eth0 = management, AVANT de couper sa route)
#    Le tunnel n'est pas ouvert ici : on l'ouvre avec "vpn up".
apk add --no-cache wireguard-tools >/dev/null 2>&1 || echo "[pc-c4] apk add wireguard-tools a échoué"
if ip link add wgtest type wireguard 2>/dev/null; then
  ip link del wgtest
else
  apk add --no-cache wireguard-go >/dev/null 2>&1 || echo "[pc-c4] apk add wireguard-go a échoué"
fi
cp /vpn.sh /usr/local/bin/vpn && chmod +x /usr/local/bin/vpn

# 2) Client DHCP : rend la main dès le bail obtenu (ou après ~30 s) et reste en
#    arrière-plan pour renouveler le bail. Journal : /var/log/udhcpc.log
cp /udhcpc.sh /etc/udhcpc-script && chmod +x /etc/udhcpc-script
ip route del default dev eth0 2>/dev/null
ip link set eth1 up
pkill udhcpc 2>/dev/null
udhcpc -i eth1 -s /etc/udhcpc-script -b -t 10 -T 3 -A 5 >/var/log/udhcpc.log 2>&1
