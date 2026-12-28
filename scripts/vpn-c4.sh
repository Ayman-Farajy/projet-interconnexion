#!/bin/sh
# Client VPN du télétravailleur (pc-c4) : vpn up | vpn down | vpn status
# Seul le trafic vers l'entreprise passe dans le tunnel ; le reste sort par la box.
CONF=/vpn/pc-c4.conf     # fichier préparé par ent-r1

case "$1" in
  up)
    ip link show wg0 >/dev/null 2>&1 && { echo "VPN déjà actif"; exit 0; }
    [ -s "$CONF" ] || { echo "Pas de $CONF : ent-r1 est-il déployé ?"; exit 1; }
    ip link add wg0 type wireguard 2>/dev/null || wireguard-go wg0 >/dev/null 2>&1
    wg setconf wg0 "$CONF" || { ip link del wg0 2>/dev/null; exit 1; }
    ip addr add 192.168.40.2/24 dev wg0
    ip link set wg0 up
    ip route add 192.168.10.0/24 dev wg0     # LAN de l'entreprise
    ip route add 192.168.30.0/24 dev wg0     # DMZ de l'entreprise
    cat /etc/resolv.conf > /etc/resolv.conf.fai
    echo "nameserver 192.168.10.10" > /etc/resolv.conf
    echo "VPN actif (192.168.40.2)"
    tel start      # le serveur téléphonique n'est joignable que par le VPN
    ;;
  down)
    ip link show wg0 >/dev/null 2>&1 || { echo "VPN déjà arrêté"; exit 0; }
    tel stop
    ip link del wg0
    cat /etc/resolv.conf.fai > /etc/resolv.conf
    echo "VPN arrêté"
    ;;
  status)
    wg show
    ;;
  *)
    echo "Usage : vpn up | down | status"
    exit 1
    ;;
esac
