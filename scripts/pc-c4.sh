#!/bin/sh
# pc-c4 : PC du particulier C4 - AUCUNE IP statique, tout vient du DHCP de la box

# Script appelé par udhcpc. Celui de l'image remplace /etc/resolv.conf avec "mv",
# ce qui échoue car Docker monte ce fichier : on écrit donc le fichier sur place.
cat > /etc/udhcpc-c4.sh <<'SCRIPT'
#!/bin/sh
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
SCRIPT
chmod +x /etc/udhcpc-c4.sh

ip route del default dev eth0 2>/dev/null
ip link set eth1 up

# Client DHCP : rend la main dès le bail obtenu (ou après ~30 s) et reste en
# arrière-plan pour renouveler le bail. Journal : /var/log/udhcpc.log
pkill udhcpc 2>/dev/null
udhcpc -i eth1 -s /etc/udhcpc-c4.sh -b -t 10 -T 3 -A 5 >/var/log/udhcpc.log 2>&1
