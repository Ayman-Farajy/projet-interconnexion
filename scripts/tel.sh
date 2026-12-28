#!/bin/sh
# Téléphone SIP en ligne de commande (baresip) :
#   tel start | stop | status | call NUMERO | hangup
# Le numéro et le mot de passe viennent de projet.clab.yml (TEL_NUMERO, TEL_MDP).
# Pas de micro : le téléphone joue /sons/NUMERO.wav et décroche tout seul.
# Le son reçu est enregistré dans /tmp/tel/. Journal : /var/log/tel.log
D=/etc/baresip

# Vrai si le téléphone tourne (sans compter les processus déjà terminés, "zombies")
actif() { pgrep -r R,S,D -x baresip >/dev/null; }

commande() {   # envoie une commande au téléphone (netstring JSON sur le port local 4444)
  actif || { echo "Téléphone arrêté (tel start)"; exit 1; }
  j="{\"command\":\"$1\",\"params\":\"$2\"}"
  printf '%d:%s,' "${#j}" "$j" | nc -q 1 127.0.0.1 4444 >/dev/null
}

case "$1" in
  start)
    actif && { echo "Téléphone déjà démarré"; exit 0; }
    mkdir -p $D /tmp/tel
    cat > $D/config <<CONF
module_path /usr/lib/baresip/modules
module g711.so
module aufile.so
module aubridge.so
module sndfile.so
module_tmp account.so
module_app menu.so
module_app ctrl_tcp.so
ctrl_tcp_listen 127.0.0.1:4444
audio_source aufile,/sons/$TEL_NUMERO.wav
audio_player aubridge,muet
audio_alert aubridge,muet
snd_path /tmp/tel
CONF
    echo "<sip:$TEL_NUMERO@voip.entreprise4.fr>;auth_pass=$TEL_MDP;answermode=auto;audio_codecs=pcma;regint=60" > $D/accounts
    : > $D/contacts
    # Carte réseau qui mène au serveur : eth1 au bureau, wg0 en télétravail.
    # Sans ça, pc-c4 s'annoncerait avec son adresse de maison, refusée par le VPN.
    carte=$(ip route get 192.168.10.30 | sed -n 's/.* dev \([^ ]*\).*/\1/p')
    nohup baresip -4 -n "$carte" -f $D -p /usr/share/baresip </dev/null >/var/log/tel.log 2>&1 &
    echo "Téléphone $TEL_NUMERO démarré"
    ;;
  stop)
    actif || { echo "Téléphone déjà arrêté"; exit 0; }
    pkill -x baresip
    for i in 1 2 3 4 5 6 7 8 9 10; do actif || break; sleep 0.3; done
    actif && pkill -9 -x baresip
    echo "Téléphone arrêté"
    ;;
  call)
    [ -n "$2" ] || { echo "Usage : tel call NUMERO"; exit 1; }
    commande dial "$2" && echo "Appel du $2 (raccrocher : tel hangup)"
    ;;
  hangup)
    commande hangup "" && echo "Raccroché"
    ;;
  status)
    tail -n 15 /var/log/tel.log
    ;;
  *)
    echo "Usage : tel start | stop | status | call NUMERO | hangup"
    exit 1
    ;;
esac
