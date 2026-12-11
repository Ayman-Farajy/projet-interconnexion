# Projet Interconnexion - Groupe R2 - AS 4

Lab Containerlab de l'AS 4 (plage `120.0.64.0/20`) : cœur opérateur en OSPF,
DNS du FAI, site principal de l'Entreprise 4 et particulier C4 (accès box-like).

## Topologie

```
                    isp-dns (120.0.64.14)
                        |
                        r1
                      /    \
                    r2 ---- r3            (OSPF area 0)
                    |        |
                 ent-r1    box-c4         (NAT, route par défaut statique)
                    |        |
                 ent-sw    pc-c4 (DHCP)
                 /    \
           ent-srv   ent-pc1
```

## Plan d'adressage

| Lien / réseau | Sous-réseau | Adresses |
|---|---|---|
| r1 - r2 | 120.0.64.0/30 | r1 eth1 .1, r2 eth1 .2 |
| r2 - r3 | 120.0.64.4/30 | r2 eth2 .5, r3 eth1 .6 |
| r3 - r1 | 120.0.64.8/30 | r3 eth2 .9, r1 eth2 .10 |
| r1 - isp-dns | 120.0.64.12/30 | r1 eth3 .13, isp-dns eth1 .14 |
| r2 - ent-r1 (WAN entreprise) | 120.0.65.0/30 | r2 eth3 .1, ent-r1 eth1 .2 |
| r3 - box-c4 (WAN C4) | 120.0.67.0/30 | r3 eth3 .1, box-c4 eth1 .2 |
| LAN Entreprise 4 | 192.168.10.0/24 | ent-r1 .1, ent-srv .10, ent-pc1 .20 |
| LAN domicile C4 | 192.168.20.0/24 | box-c4 .1, pc-c4 en DHCP (.100 à .150) |

Libre dans le /20 : `120.0.66.0/24` et `120.0.68.0` à `120.0.79.255`
(site secondaire d'un voisin, particulier du groupe (x+2)%N, liens eBGP).

## Choix

- OSPF area 0 uniquement sur r1, r2, r3 (router-id 4.4.4.1 à 4.4.4.3),
  liens du cœur en `point-to-point`.
- Les clients (ent-r1, box-c4) ne font pas d'OSPF : route par défaut statique
  vers leur routeur d'accès, LAN privés cachés par le NAT.
- Les /30 WAN sont annoncés dans OSPF avec l'interface côté client en
  `ip ospf passive` : tout le cœur sait joindre les clients.
- box-c4 distribue les adresses en DHCP (dnsmasq) : le PC du particulier n'a
  aucune configuration.
- isp-dns (dnsmasq) gère les zones `as4.net` et `entreprise4.fr`.
- ent-r1 publie le serveur web interne : `120.0.65.2:80` -> `192.168.10.10:80`.

## Déploiement

```bash
git pull --rebase origin main
sudo containerlab deploy -t projet.clab.yml --reconfigure
```

isp-dns et box-c4 installent dnsmasq avec `apk` au démarrage : les conteneurs
doivent avoir accès à Internet par le réseau de management.

Après des modifications dans `vtysh` (`write memory`) :

```bash
sudo chown -R $USER:$USER configs/
git add . && git commit -m "..." && git push origin main
```

## Tests

```bash
docker exec -it clab-projet-r1 vtysh -c "show ip ospf neighbor"   # 2 voisins Full
docker exec -it clab-projet-r1 vtysh -c "show ip route ospf"      # 120.0.65.0/30 et 120.0.67.0/30
docker exec -it clab-projet-ent-pc1 ping -c 2 192.168.10.10
docker exec -it clab-projet-ent-pc1 ping -c 2 120.0.64.14
docker exec -it clab-projet-pc-c4 ip -4 addr show eth1             # IP reçue par DHCP
docker exec -it clab-projet-pc-c4 ping -c 2 120.0.65.2
docker exec -it clab-projet-pc-c4 nslookup www.entreprise4.fr 120.0.64.14
docker exec -it clab-projet-pc-c4 curl -s http://www.entreprise4.fr
```

Journaux utiles : `/var/log/dnsmasq.log` (isp-dns, box-c4),
`/var/log/udhcpc.log` (pc-c4).
