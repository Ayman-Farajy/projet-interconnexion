#!/bin/sh
# ent-r1 : routeur de bordure (CPE) de l'Entreprise 4
# Les IP et la route par défaut sont dans configs/ent-r1/frr.conf (FRR).
# Ce script ajoute : pare-feu, NAT, DHCP du LAN et VPN WireGuard.
#   eth1 = Internet (r2)   eth2 = LAN   eth3 = DMZ   wg0 = VPN

sysctl -w net.ipv4.ip_forward=1 >/dev/null

# ---------- 1) Pare-feu : tout ce qui n'est pas autorisé est interdit ----------
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -F INPUT
iptables -F FORWARD

# Trafic qui traverse le routeur
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT          # réponses
iptables -A FORWARD -i eth1 -o eth3 -d 192.168.30.10 -p tcp --dport 80 -j ACCEPT  # Internet -> DMZ : web seulement
iptables -A FORWARD -i eth2 -o eth3 -j ACCEPT                                     # LAN -> DMZ
iptables -A FORWARD -i eth2 -o eth1 -j ACCEPT                                     # LAN -> Internet
iptables -A FORWARD -i wg0 -o eth2 -j ACCEPT                                      # VPN -> LAN
iptables -A FORWARD -i wg0 -o eth3 -j ACCEPT                                      # VPN -> DMZ
iptables -A FORWARD -i eth2 -o wg0 -j ACCEPT                                      # LAN -> VPN (appels vers le télétravailleur)
# Internet -> LAN, DMZ -> LAN et DMZ -> Internet : interdits par la politique DROP

# Trafic destiné au routeur lui-même
iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A INPUT -p icmp --icmp-type echo-request -j ACCEPT                      # ping (diagnostic)
iptables -A INPUT -i eth1 -p udp --dport 51820 -j ACCEPT                          # WireGuard
iptables -A INPUT -i eth2 -p udp --dport 67 -j ACCEPT                             # DHCP du LAN

# ---------- 2) NAT ----------
nat() { iptables -t nat -C "$@" 2>/dev/null || iptables -t nat -A "$@"; }
# Le LAN sort avec l'adresse publique 120.0.65.2
nat POSTROUTING -s 192.168.10.0/24 -o eth1 -j MASQUERADE
# www.entreprise4.fr : 120.0.65.2:80 -> ent-web (DMZ)
nat PREROUTING -i eth1 -d 120.0.65.2 -p tcp --dport 80 -j DNAT --to-destination 192.168.30.10:80

# ---------- 3) Paquets (via eth0 = management, AVANT de couper sa route) ----------
apk add --no-cache dnsmasq wireguard-tools >/dev/null 2>&1 ||
  echo "[ent-r1] apk add dnsmasq wireguard-tools a échoué"
# Noyau sans WireGuard : on prend la version qui tourne hors du noyau
if ip link add wgtest type wireguard 2>/dev/null; then
  ip link del wgtest
else
  apk add --no-cache wireguard-go >/dev/null 2>&1 || echo "[ent-r1] apk add wireguard-go a échoué"
fi

# Le trafic doit sortir par le FAI (r2), pas par le réseau de management de Docker.
# Une fois la route de eth0 supprimée, zebra installe la route statique vers 120.0.65.1.
ip route del default dev eth0 2>/dev/null

# ---------- 4) DHCP du LAN (attend que eth2 ait son IP, posée par FRR) ----------
for i in $(seq 1 90); do
  ip -4 addr show dev eth2 | grep -q "192.168.10.1/" && break
  sleep 1
done
pkill dnsmasq 2>/dev/null
dnsmasq --conf-file=/etc/dnsmasq-ent.conf

# ---------- 5) VPN WireGuard ----------
# Les clés sont créées à chaque déploiement : aucune clé privée dans le dépôt Git.
umask 077
wg genkey > /etc/wg-serveur.key
wg genkey > /etc/wg-client.key
cat > /etc/wg0.conf <<CONF
[Interface]
PrivateKey = $(cat /etc/wg-serveur.key)
ListenPort = 51820

# pc-c4 (télétravail)
[Peer]
PublicKey = $(wg pubkey < /etc/wg-client.key)
AllowedIPs = 192.168.40.2/32
CONF
# Fichier remis au télétravailleur (dossier vpn/, ignoré par Git)
cat > /vpn/pc-c4.conf <<CONF
[Interface]
PrivateKey = $(cat /etc/wg-client.key)

# ent-r1
[Peer]
PublicKey = $(wg pubkey < /etc/wg-serveur.key)
Endpoint = 120.0.65.2:51820
AllowedIPs = 192.168.10.0/24, 192.168.30.0/24, 192.168.40.0/24
PersistentKeepalive = 25
CONF
rm -f /etc/wg-client.key

ip link show wg0 >/dev/null 2>&1 ||
  ip link add wg0 type wireguard 2>/dev/null ||
  wireguard-go wg0 >/dev/null 2>&1
wg setconf wg0 /etc/wg0.conf
ip link set wg0 up          # l'IP 192.168.40.1 est posée par FRR
