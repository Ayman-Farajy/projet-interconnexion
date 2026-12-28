# Projet Interconnexion - Groupe R2 - AS 4

Lab Containerlab de l'AS 4 (plage `120.0.64.0/20`) : cœur opérateur en OSPF,
DNS du FAI, site principal de l'Entreprise 4 (LAN, DMZ, pare-feu, VPN, VoIP) et
particulier C4 (accès box-like).

## Topologie

```
                    isp-dns (120.0.64.14)
                        |
                        r1
                      /    \
                    r2 ---- r3            (OSPF area 0)
                    |        |
      ent-web --- ent-r1    box-c4
       (DMZ)        |        |
                 ent-sw    pc-c4 ..... VPN WireGuard vers ent-r1
                 /    \
           ent-srv   ent-pc1, ent-voip (Asterisk), ent-tel1
```

À faire une fois avant le premier déploiement (image de la téléphonie) :

```bash
docker build -t as4-voip images/voip
```

## Plan d'adressage

| Lien / réseau | Sous-réseau | Adresses |
|---|---|---|
| r1 - r2 | 120.0.64.0/30 | r1 eth1 .1, r2 eth1 .2 |
| r2 - r3 | 120.0.64.4/30 | r2 eth2 .5, r3 eth1 .6 |
| r3 - r1 | 120.0.64.8/30 | r3 eth2 .9, r1 eth2 .10 |
| r1 - isp-dns | 120.0.64.12/30 | r1 eth3 .13, isp-dns eth1 .14 |
| r2 - ent-r1 (WAN entreprise) | 120.0.65.0/30 | r2 eth3 .1, ent-r1 eth1 .2 |
| r3 - box-c4 (WAN C4) | 120.0.67.0/30 | r3 eth3 .1, box-c4 eth1 .2 en DHCP (serveur : r3) |
| LAN Entreprise 4 | 192.168.10.0/24 | ent-r1 eth2 .1, ent-srv .10, ent-voip .30, ent-pc1 et ent-tel1 en DHCP (.100 à .150, serveur : ent-r1) |
| DMZ Entreprise 4 | 192.168.30.0/24 | ent-r1 eth3 .1, ent-web .10 |
| VPN télétravail (WireGuard) | 192.168.40.0/24 | ent-r1 wg0 .1, pc-c4 wg0 .2 |
| LAN domicile C4 | 192.168.20.0/24 | box-c4 .1, pc-c4 en DHCP (.100 à .150) |

## Téléphonie (VoIP)

| Numéro | Poste |
|---|---|
| 100 | ent-tel1 (bureau) |
| 101 | pc-c4 (télétravail, après `vpn up`) |
| 600 | Test d'écho |

Sur un téléphone : `tel call 101`, `tel hangup`, `tel status`.
