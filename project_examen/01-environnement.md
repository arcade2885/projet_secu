# 01 — Environnement de l'examen : VM, images, pare-feu

*(Cette section est la tête du rendu exigée par l'énoncé du projet.)*

## 1. Images Docker de la VM d'examen

Pré-tirées **avant** le confinement réseau (l'examen se déroule sans Internet). Tags épinglés =
mêmes versions que les TPs, donc zéro surprise pour l'étudiant et corrigés stables.

| Image | Taille ≈ | Rôle dans l'examen | Origine |
|---|---|---|---|
| `nginx:alpine` | ~ 40 Mo | Partie A — copie locale du site ACME (port 8080) | TP1 |
| `httpd:2.4.69` | ~ 35 Mo | Partie B — serveur web DMZ `172.21.0.10` | TP2 |
| `redis:7.4.11` | ~ 120 Mo | Partie B — Redis sans auth `172.21.0.13` | TP2 |
| `alpine:3.22` | ~ 8 Mo | Partie B — hôte « discret » `172.21.0.14` (nuance découverte) | TP2 |
| `mysql:8.0.43` | ~ 600 Mo | Partie B — base RH `172.22.0.12` (+ secret system_config) | TP2 |
| `tandrup/snmpsim:v0.4` | ~ 150 Mo | Partie B — faux routeur SNMP `172.22.0.14` (UDP/161) | TP2 |
| `tp2-acme-ssh:latest` *(build)* | ~ 200 Mo | Partie B — OpenSSH DMZ `172.21.0.11` | build `secu_tp/TP2-reconnaissance-reseau/cibles/ssh` |
| `tp2-acme-smb:20261020` *(build)* | ~ 300 Mo | Partie B — Samba `172.22.0.13` (public invité + staff) | build `…/cibles/smb` |
| `bkimminich/juice-shop:v20.3.0` | ~ 950 Mo | Partie D — site e-commerce à auditer (port 3000) | TP4/TP5 |

Total ≈ **2,4 Go**. Préparation prof :

```bash
cd project_examen/lab && docker compose build --pull && docker compose pull   # avant le blocage réseau
python3 make_pcaps.py                        # génère lab/captures/*.pcap (scapy nécessaire une fois)
searchsploit -u                              # base exploit-db hors ligne (partie B, optionnelle)
export EXAM_CTF_KEY="$(openssl rand -hex 16)"   # clé CTF de la session → partie D (voir README)
python3 juice_ctf_codes.py                   # codes attendus des défis pour la copie prof
```

**Images volontairement absentes :** celles des labs SEED du TP3 (~1,5 Go — la partie C analyse des
PCAP, elle n'exécute aucune attaque), Metasploit et `metasploitable` (TP6 hors examen), SET (le
clonage de portail ne s'évalue pas sans victime ni réseau).

## 2. Programmes installés dans la VM d'examen

Base : Kali à jour, préparée **avant** le confinement. Tout est déjà utilisé en TP — l'examen
n'introduit aucun outil nouveau.

| Objectif | Paquets / commandes | Partie |
|---|---|---|
| Scan réseau | `nmap` (avec scripts NSE), `redis-tools` (`redis-cli`) | B |
| Énumération services | `smbclient`, client MySQL/MariaDB, `snmp` + `snmpwalk` | B |
| Analyse de captures | `wireshark`, `tshark` | C |
| OSINT / fichiers | `libimage-exiftool-perl` (`exiftool`), `binwalk`, `zbar-tools` (`zbarimg`), `file`, `strings`, `base64`, navigateur (`Ctrl+U`) | A |
| Web | `burpsuite` (Community), `curl` | D |
| Recherche vulnérabilités hors ligne | `searchsploit` (base mise à jour par `searchsploit -u` avant l'examen) | B (bonus) |
| Cadeaux hash (bonus) | `john` | D (bonus) |

Inutiles et donc absents : `setoolkit`, Metasploit, outils d'attaque live ARP/DNS/TCP du TP3.

## 3. Pare-feu de l'examen — sites autorisés

**Liste des sites autorisés à traverser le pare-feu : AUCUN.** L'examen est confiné à 100 % :
sorties Internet (TCP/UDP, DNS inclus) bloquées par défaut ; seuls les réseaux Docker du labo
(`172.21.0.0/24`, `172.22.0.0/24`) et la boucle locale (`127.0.0.1:8080`, `127.0.0.1:3000`) sont joignables.

Justification :
- **Tout est local par construction** — le sujet ne demande aucune ressource externe (base
  `searchsploit` mise à jour avant, PCAP fournis, cibles dans la VM). Autoriser un seul site
  (moteur de recherche, dictionnaire de mots de passe en ligne…) recrée une inégalité d'accès
  et une faille d'étanchéité pour zéro bénéfice pédagogique.
- Cohérent avec l'énoncé du cours : « sans accès à Internet » = la contrainte est **testée**, pas
  supposée (d'où le contrôle `curl -m 5 https://example.com` qui doit échouer, cf. README).

Exemple de mise en œuvre sur la VM hôte de salle (appliqué par le prof ou le script de session) :

```bash
# Tout bloquer sauf les réseaux du labo et la boucle locale
sudo iptables -P FORWARD DROP
sudo iptables -A INPUT  -i br-+ -j ACCEPT        # bridges Docker du labo
sudo iptables -A OUTPUT -d 127.0.0.0/8,172.21.0.0/16,172.22.0.0/16 -j ACCEPT
sudo iptables -A OUTPUT -p udp --dport 53 -j DROP # pas de DNS de secours
sudo iptables -A OUTPUT -j DROP
```

*(Le seul assouplissement défendable : NTP pour l'horloge — inutile ici, les horodatages des traces
n'appartiennent pas à la notation.)*
