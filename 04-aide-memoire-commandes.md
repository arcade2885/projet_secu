# Aide-mémoire — commandes à connaître (remis pendant l'examen)

Document **autorisé**, déposé dans `~/examen/` sur la VM et distribué sur papier : il donne la **syntaxe
générale** de ce que tu dois savoir faire. Il ne contient **aucune valeur du labo** — pas d'IP de cible, pas
d'identifiant, pas de nom de fichier à télécharger, pas de jeton. Ces valeurs se trouvent dans le labo, et
c'est justement l'exercice. Les `<angles>` sont à remplacer par ce que tu as découvert.

Ce document t'aide à ne pas perdre de temps sur l'outil ; il ne remplace pas l'interprétation demandée :
les conclusions (nom d'une attaque, explication d'un écart de scan, risque réel) restent à rédiger.

> **Règle du jeu** : aller chercher une réponse en lisant la configuration du labo ou en interrogeant les
> conteneurs (`docker inspect`, `docker exec`) n'est pas l'exercice demandé — et ça ne produit aucune des
> rubriques notées (commande de découverte, condition d'accès, limite de la preuve). Tu seras interrogé là-
> dessus à l'oral.

---

## 0. Réflexes de méthode (avant toute chose)

```bash
mkdir -p ~/examen-rendu && cd ~/examen-rendu      # ton dossier de rendu
ls -la ~/examen/captures/                          # les trois captures de la partie C
curl -sI http://localhost:8080 | head -1           # le site ACME répond (200)
curl -sI http://localhost:3000 | head -1           # Juice Shop répond
```

- **Toute réponse = une preuve** : capture d'écran nommée comme demandé (`A1-trouvaille1.png`,
  `B2-constat1.png`…) ou sortie recopiée dans la feuille. Renomme tes captures **au fur et à mesure**.
- Garde un terminal avec l'historique (`history | tail -30`) : tu devras **recopier la commande exacte**
  qui a produit chaque preuve.
- `man <cmd>` et `<cmd> --help` sont tes seuls « accès Internet » — ils marchent hors ligne.
- Périmètre autorisé uniquement : `172.21.0.0/24`, `172.22.0.0/24`, `localhost:8080`, `localhost:3000`.
  **Jamais d'écriture** sur une cible (ni Redis, ni MySQL, ni fichiers) : lecture seule, comme en audit réel.

---

## Partie A — OSINT sur le site local (`http://localhost:8080`)

| Chercher | Commande / méthode | Ce que ça peut révéler |
|---|---|---|
| Code source d'une page | navigateur `Ctrl+U`, ou `curl -s http://localhost:8080/ \| less` | commentaires oubliés, chemins « internes » |
| Fichier d'exclusion des robots | `curl -s http://localhost:8080/robots.txt` (nom = convention, pas une réponse) | un chemin volontairement caché mais quand même accessible → y aller avec le navigateur |
| Dossier listable (autoindex) | ouvrir dans le navigateur les chemins vus dans le code source ou le fichier d'exclusion ; `curl -s http://localhost:8080/<dossier>/ \| grep -o 'href="[^"]*"'` | tout ce qui est listé est public, y compris un fichier « ne pas publier » |
| Métadonnées d'une image | `exiftool <image>` (GPS, appareil, date) ; `strings <fichier> \| less` | une info non destinée à être publiée |
| Fichier Word / OpenDocument | `file <document>` puis `unzip -o <document> -d doc/ && cat doc/docProps/core.xml` (ou `exiftool`) | **auteur interne**, dates de création/modification |
| Archive cachée dans un fichier | `binwalk <fichier>` puis `binwalk -e <fichier>` ; vérifier avec `file`, `unzip -l` | un fichier « normal » contient autre chose |
| Chaîne encodée (base64) | la reconnaître (`…=`, `A-Za-z0-9+/`) puis `echo '<chaine>' \| base64 -d` | le base64 est un **encodage**, pas une protection |
| QR code affiché sur la page | télécharger l'image puis `zbarimg <image>.png` | le QR encode souvent plus que ce qu'on voit (Wi-Fi, texte) |

Réflexe : un fichier **téléchargé** (`curl -s -O http://localhost:8080/<dossier>/<fichier>` — le `-O` conserve
le nom) puis analysé hors ligne (`file`, `strings`, `exiftool`, `binwalk`) donne plus que la page qui
l'affiche. Et pour le profil de la cible, chaque ligne doit citer **la page** d'où elle sort — y compris
l'adresse e-mail que tu **déduis** du format publié (vérifie ce format sur la page qui l'explique).

---

## Partie B — surface d'attaque du réseau interne

### Découvrir les hôtes et les ports

```bash
sudo nmap -sn 172.21.0.0/24              # qui est vivant (découvre aussi un hôte sans port ouvert)
sudo nmap -sV -p- --min-rate 1000 <IP>   # TOUS les ports + version du service (le plus utile)
sudo nmap -sV -p 22,80,445,3306 <IP>     # scan ciblé, rapide — puis ajoute tout port que tu découvres
sudo nmap -sU -p 53,123,161-162 <IP>     # ports UDP courants (un service UDP est invisible au scan TCP seul)
```

À faire pour B1 (la question porte sur l'**écart** entre tes scans) : compare un scan **par défaut**, un scan
`-p-`, et un scan `-sU` sur les mêmes hôtes. Quand une cible ou un port apparaît dans l'un et pas dans
l'autre, regarde le **numéro de port** et le **protocole** testés — c'est ton explication. De même,
« répond au ping » et « a un port ouvert » ne sont pas la même information : garde les deux distincts.

Autres façons de lire une bannière (quand `nmap` ne suffit pas) :

```bash
curl -i http://<IP>/                 # en-tête Server: → logiciel et version du serveur web
nc <IP> 22                           # bannière SSH ; Ctrl+C pour sortir
redis-cli -h <IP> PING               # le service répond-il sans identifiant ?
snmpwalk -v2c -c <communaute> <IP> 1.3.6.1.2.1.1   # SNMP (UDP) : sysDescr = empreinte de l'équipement
```

### Les services à savoir interroger (lecture seule)

```bash
# Redis — la commande INFO suffit à montrer si un secret est demandé
redis-cli -h <IP> INFO | head -20
redis-cli -h <IP> KEYS '*'           # ce qui est lisible (ne JAMAIS faire SET/DEL : écriture)

# SMB — partages visibles, puis contenu d'un partage en invité (-N = pas d'identifiant)
smbclient -L //<IP> -N
smbclient //<IP>/<partage> -N -c 'ls'
smbclient //<IP>/<partage> -N -c 'get <fichier>' && cat <fichier>

# MySQL — les identifiants d'un service interne se cherchent dans ce que les partages accessibles
# laissent lire (un partage « invité » peut contenir une note de l'IT). Une fois trouvés :
mysql -h <IP> -u<compte> -p -e "show databases; show tables from <base>;"
mysql -h <IP> -u<compte> -p -e "select * from <base>.<table>"   # une table de config vaut souvent le détour

# SUID / fichiers locaux (bonus, hors réseau)
find / -perm -4000 -type f 2>/dev/null | head    # binaire SUID = s'exécute avec les droits du propriétaire
```

Si `mysql` renvoie `ERROR 2026 … self-signed certificate`, le réglage client manque : **lève la main**,
ce n'est pas une question à traiter (le prof débloque sans donner la réponse).

Bonus hors ligne (aucune exécution d'exploit) : `searchsploit redis`, `searchsploit apache 2.4` → lis le
fichier `.txt` et dis **pourquoi** ce numéro concerne cette version.

### Format attendu pour un constat B2 (ne pas oublier une rubrique)

`preuve (commande + sortie)` · `condition d'accès` (invité / compte fourni / secret découvert) ·
`risque réel` · **`ce que la preuve ne démontre PAS`** · `protection + comment vérifier sans casser
l'usage légitime`. Logique de vérification non cassante (à transposer à **ton** constat) : après avoir posé
la protection, relancer la même commande **avec** le secret autorisé (ça doit passer) et **sans** (ça doit
échouer) — deux captures, pas une.

---

## Partie C — analyse des captures (`~/examen/captures/`)

### Deux outils, mêmes filtres

```bash
wireshark capture-arp-telnet.pcap &      # interface graphique
tshark -r capture-dns.pcap | head        # ligne de commande (idéal pour compter)
tshark -r f.pcap -q -z io,stat,0         # statistiques d'entrées/sorties
tshark -r f.pcap -q -z conv,tcp          # conversations TCP (qui parle à qui, combien)
```

Dans Wireshark : clic droit sur une trame → **Apply as Filter** ; clic droit → **Follow → TCP Stream**
(affiche le contenu d'une session en clair) ; **Statistics → Conversations / Endpoints**.
⚠️ La barre du haut est un **filtre d'affichage**, la fenêtre de capture utilise une **syntaxe différente** :
ne confonds pas les deux.

### Les filtres d'affichage à connaître par cœur

| Objectif | Filtre | Ce que tu compares ensuite (à écrire dans la copie) |
|---|---|---|
| Tout ARP | `arp` | `eth.src`, `arp.sender_proto_ip`, `arp.opcode` — qui annonce quelle IP, avec quelle MAC ? |
| Annonces ARP non sollicitées | `arp.opcode == 3` | une même IP vue avec **plusieurs MAC** ? la première réponse diffère-t-elle des suivantes ? |
| Traffic Telnet (en clair) | `telnet` ou `tcp.port == 23` | *Follow → TCP Stream* : que lit-on en clair, et vers quelle MAC va le trafic ? |
| Qui relaie le trafic | `eth.src == <MAC>` + `ip.dst != <IP victime>` | la MAC de la couche 2 correspond-elle à celle de la destination voulue ? |
| Réponses DNS uniquement | `dns.flags.response == 1` | `dns.a`, **`dns.ttl`**, `dns.auth.name` (section *authority*) |
| Comparer deux réponses DNS | même filtre, trames successives | qu'est-ce qui change entre elles — la valeur **et** sa durée de vie ? qui l'affirme ? |
| SYN sans ACK (demi-connexions) | `tcp.flags.syn == 1 && tcp.flags.ack == 0` | nombre de trames, `ip.src`, `eth.src` : sources uniques ou nombreuses ? |
| Réponses du serveur | `tcp.flags.syn == 1 && tcp.flags.ack == 1` | rapport entre SYN envoyés et SYN-ACK reçus (des deux côtés) |

### Compter avec tshark (utile pour C3)

```bash
tshark -r f.pcap -Y "tcp.flags.syn==1 && tcp.flags.ack==0" | wc -l          # nombre de demi-connexions
tshark -r f.pcap -Y "tcp.flags.syn==1 && tcp.flags.ack==0" -T fields -e ip.src  | sort -u | wc -l
tshark -r f.pcap -Y "tcp.flags.syn==1 && tcp.flags.ack==0" -T fields -e eth.src | sort -u | wc -l
```

Compare ces trois nombres : ce qu'ils disent **ensemble** est ta preuve (et compte aussi les tentatives du
client légitime, SYN répétés sans réponse, pour montrer l'effet **subi**).

Pour chaque capture : **nom de l'attaque → deux preuves avec champs et valeurs → parade**. Cite des valeurs
lues dans la trame (« `dns.ttl` = … », « opcode 3 »), jamais « ça ressemble à… ». Le nom de l'attaque n'est
pas donné dans le sujet : c'est ta conclusion, elle doit suivre de tes deux preuves.

---

## Partie D — audit du site e-commerce (`http://localhost:3000`)

```bash
curl -sI http://localhost:3000 | head -1     # l'application répond
```

⚠️ **Burp écoute par défaut sur `127.0.0.1:8080`, et le site ACME occupe déjà ce port.** Dans Burp :
*Proxy → Options → Add* un listener sur **`127.0.0.1:8090`**, puis pointe le navigateur (paramètres de
proxy / extension type FoxyProxy) vers `8090`. Si la page ne charge pas, vérifie d'abord ce port.

Méthode de travail : **Proxy → Intercept on** pour voir une requête, clic droit → **Send to Repeater**,
modifie un paramètre dans Repeater et **compare la réponse avant/après**. Garde les deux captures :
la requête trafiquée **et** le résultat (le code du défi s'affiche à l'écran quand il est résolu).

Sondes utiles pour tester un champ (à toi de trouver ce qui fonctionne, c'est vu aux TP 4-5) : apostrophe
`'`, guillemet `"`, commentaire `--`, et observer **comment la réponse change** (message d'erreur SQL,
page normale, redirection). Ce qu'on attend en explication : *ce que ta saisie est devenue dans la requête*
et *la défense structurelle* (pas « filtrer les apostrophes »).

Pour un défi de type « objet appartenant à quelqu'un d'autre », le point à expliquer n'est pas l'astuce mais
**ce que le serveur ne vérifie pas**. Pour un total négatif : ce qui est accepté dans un champ numérique et
ce que le code en déduit.

---

## QCM — notions à revoir (les réponses ne sont pas ici)

Ce qui est demandé, c'est de savoir distinguer : opération **passive vs active** (ce qui touche ou non la
cible) · **encodage vs chiffrement vs hachage** · ARP : ce qui rend une réponse crue · SYN flood : quelle
ressource s'épuise exactement · parade *structurelle* aux injections SQL · IDOR : quel contrôle manque côté
serveur · ce que fait le bit **SUID** · empoisonnement de cache DNS : ce qui fait expirer la supercherie.

## Ce qui n'est PAS demandé (et donc absent de la VM)

Metasploit, `setoolkit`, attaques ARP/DNS live (`ettercap`, `dsniff`, `hping3`), tout outil d'attaque réelle :
la partie C est une **analyse de défenseur** sur des captures déjà faites. Ne cherche pas ces outils, ils ne
sont pas là et ne seraient pas utilisables dans le périmètre.

## En cas de blocage

1. Relis l'énoncé : la contrainte manquante est presque toujours écrite (format de preuve, rubrique).
2. Vérifie que tu es dans le bon dossier / sur le bon port (`8080` site ACME, `3000` Juice Shop).
3. **Lève la main** pour un souci d'environnement (service éteint, erreur TLS MySQL, port Burp) : c'est traité
   immédiatement et sans pénalité. Une question de compréhension se traite avec le prof à la fin.
