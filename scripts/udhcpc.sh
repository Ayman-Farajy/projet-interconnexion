#!/bin/sh
# Script appelé par le client DHCP (udhcpc) de box-c4, pc-c4 et ent-pc1.
# Celui de l'image remplace /etc/resolv.conf avec "mv", ce qui échoue car Docker
# monte ce fichier : on l'écrit donc sur place.
case "$1" in
  deconfig)
    ip -4 addr flush dev "$interface"
    ip link set "$interface" up
    ;;
  bound|renew)
    ip -4 addr show dev "$interface" | grep -q "inet $ip/$mask " || {
      ip -4 addr flush dev "$interface"
      ip addr add "$ip/$mask" dev "$interface"
    }
    for gw in $router; do
      ip route replace default via "$gw" dev "$interface"
      break
    done
    if [ -n "$dns" ]; then
      : > /etc/resolv.conf
      for d in $dns; do echo "nameserver $d" >> /etc/resolv.conf; done
    fi
    ;;
esac
exit 0
