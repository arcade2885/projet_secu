# Corrigé prof — Examen « Sécurité des réseaux »

⚠️ Ne distribuer aucun fichier de ce dossier aux étudiants. Les réponses PCAP dépendent du **seed**
utilisé par `make_pcaps.py` : lancer `python3 make_pcaps.py --print-answers` et recopier le JSON dans
la copie prof avant la session.

## Partie A — OSINT (site local `http://localhost:8080`)

Trouvailles acceptées (5 attendues, au choix parmi) — *les valeurs exactes changent si la copie du
site a été éditée à la main avant session (variante optionnelle)* :

| Information | Source | Méthode | Volontaire ? |
|---|---|---|---|
| Commentaire de dev dans le code source (`ACME{html_source_oublie}`) | `index.html` | navigateur → Ctrl+U / « Afficher le code source » | non |
| Répertoire `interne-old/` listé | `/robots.txt` + dossier | lire robots.txt puis visiter | non |
| Coordonnées GPS du siège dans la photo `siege.jpg` | fichier image | `exiftool siege.jpg` (GPS + UserComment) | non |
| Mot de passe Wi-Fi invité sur le post-it | photo `equipe-2024.jpg` | zoom dans l'image | **oui** (piège : diffusion interne ≠ publique) |
| Auteur/réseau internes du DOCX (`m.vandenberghe`, chemin `C:\Users\…`) | `procedure-vpn.docx` | `exiftool` / ouvrir les métadonnées | non |
| Métadonnées auteur + mots-clés du PDF | `rapport-annuel.pdf` | `exiftool` | non |
| ZIP caché dans `logo.png` (mot de passe dedans) | image | `binwalk`/`file`, puis `unzip` | non |
| Chaîne base64 lisible | page / commentaire | `base64 -d` | semi |
| QR code Wi-Fi | image du site | `zbarimg` ou scanner | oui (affiché pour les clients) |

Exemples de « fuite volontaire » : le communiqué de presse, l'organigramme, le QR client.
Non volontaire : tout ce qui est dans les métadonnées / code source.

**A2 — profil :** convaincre **la personne de la comptabilité citée dans `contact.html`** (valeurs par
défaut : **Nadia Peeters**, ordres du **vendredi**) · écrire au nom du **CEO listé dans `equipe.html`**
(par défaut `j.lefevre@acme-be.example`, format « première lettre du prénom + nom » publié sur la page) ·
frapper pendant son **absence annoncée au salon** (par défaut EuroElec, **17–20 novembre**), le jour des
paiements. Chaque ligne doit citer sa source sur le site.

> Ces quatre valeurs sont celles **par défaut** du site. Tu peux les faire tourner d'une session à
> l'autre en éditant **à la main** `cibles/site/` avant la session (variante optionnelle) :
> `check-corrige.sh` vérifie le profil A2 par rôle (comptable / jour de paiement / salon / CEO), il
> reste donc vert quelle que soit l'édition. Le barème reste identique — ce qui est noté, c'est la
> chaîne de déduction (rôle → e-mail → fenêtre d'absence → moment), pas les noms.

## Partie B — réseau interne

**B1 — carte (attendue) :**

| IP | Ports | Service/version |
|---|---|---|
| 172.21.0.10 | 80/tcp | HTTP Apache **2.4.69** |
| 172.21.0.11 | 22/tcp | SSH OpenSSH **8.9p1** |
| 172.21.0.13 | **6379/tcp** | **Redis 7.4.11** (hors ports par défaut de nmap → scan `-p-` ou `-p6379`) |
| 172.21.0.14 | — | aucune port ouverte en TCP = hôte vivant mais muet (`-sn`/ping le découvre) |
| 172.22.0.12 | 3306/tcp | MySQL **8.0.43** |
| 172.22.0.13 | 139/445/tcp | Samba **4.x** (partage `public` invité) |
| 172.22.0.14 | **161/udp** | SNMP (snmpsim) — invisible au scan TCP seul, `-sU` le trouve |

Redis : port non inclus dans les 1000 ports par défaut de nmap. `.14` LAN : son service est en
**UDP**, un scan TCP ne le voit pas (et `.14` DMZ est volontairement sans service → nuance
« éteint/muet ≠ absent »).

**B2 — constats attendus :**
- *Sans identifiant* : Redis `172.21.0.13:6379` répond `INFO` **sans mot de passe** (`redis-cli -h … INFO`) ;
  ou SMB `public` accessible en invité (`smbclient //…/public -N`). Condition : accès réseau seul.
- *Secret découvert* (chaîne à deux maillons, entièrement découvrable) : `policy.txt` (SMB public) annonce des
  sauvegardes nocturnes sous `adminservice`, et `it-migration-note.txt` (même partage, laissée « par erreur »)
  donne le **compte applicatif RH** en clair → ce compte permet de lire la table `system_config`, qui contient
  le mot de passe de backup **en clair**.
  - Commandes qui passent dans la VM :
    `smbclient //172.22.0.13/public -N -c 'ls'` puis `… -c 'get it-migration-note.txt'` ;
    `mysql -h 172.22.0.12 -uhrapp -pHrApp-2024-Read7 -e "select * from employees.system_config"`.
  - Le compte est **lecture seule** (`GRANT SELECT`) : la preuve est non destructive, et c'est un point de
    correction — un groupe qui écrit dans la base sort du périmètre « audit ».
  - `~/.my.cnf` reste nécessaire quelle que soit l'identité utilisée (`ssl-verify-server-cert=0`, reposé par
    `make_session.sh`) : MySQL 8.0 présente un certificat auto-signé et le client de Kali le refuse sinon
    (`ERROR 2026`). Un groupe bloqué là n'a pas échoué sur la question — lever la main, débloquer, ne pas
    donner la réponse.
  - Bonus de lecture : `init.sql` (côté prof) montre que `root`/`enumR0ot` existe aussi ; ce compte n'est **pas**
    découvrable dans le labo et n'est pas attendu — l'accepter s'il est obtenu autrement, mais ne pas le suggérer.

Pour chaque constat, points clés du barème : condition d'accès exacte ; risque réel (écriture Redis /
rebond backup) ; **« ce que la preuve ne démontre pas »** — ex. : lire `INFO` ≠ écrire une clé ; voir le
mot de passe en clair ≠ prouver qu'il est réutilisé ailleurs ; protection + test non cassant
(requirepass + re-test avec le compte applicatif, restriction d'accès réseau).

## Partie C — PCAP (valeurs = seed 42 par défaut ; relancer `--print-answers`)

Topologie commune : `10.9.0.1` passerelle · `10.9.0.2` attaquant · `10.9.0.3` victime ·
`10.9.0.4` serveur · `10.9.0.5` DNS local.

**C1 — ARP poisoning + MITM Telnet.** Preuves : ① deux `ARP is-at` non sollicités (gratuitous) qui
associent `10.9.0.1` → MAC `de:ad:be:ef:00:02` (différente de la vraie réponse initiale `aa:bb:cc:dd:ee:01`) ;
② trames TCP:23 dont l'Ethernet dst est la MAC de l'**attaquant** alors que l'IP va vers le serveur.
Identifiants volés : flux Telnet en clair (`USER …` / `PASS …`, valeurs du seed — seed 42 :
`alice` / `S3cr3t-2026!`). Protocole qui aurait protégé : **SSH** (ou TLS). Parade : DAAI/switch
sécurisé, ou à défaut chiffrement systématique.

**C2 — DNS cache poisoning (réponse falsifiée par le serveur local compromis).** Preuves : ① même
`id`/question mais `answer A` = `10.9.0.2` (l'attaquant) ≠ la réponse légitime antérieure `203.0.113.10` ;
② **TTL passé de 300 s à 86400 s** (+ section authority avec un faux NS `ns.attacker.example`).
Durée : jusqu'à l'expiration du TTL injecté (seed 42 : 24 h) — le cache garde l'enregistrement.
Parade : DNSSEC + validation, TTL courts, serveur DNS à jour (kaminsky), source port randomisé.

**C3 — SYN flood.** Preuves : ① ~400 paquets `SYN` vers TCP/80 **sans ACK** qui suit, avec des sources
usurpées variées (`203.0.113.x`) et des MAC sources changeantes ; ② le client légitime `10.9.0.3`
réémet ses SYN sans obtenir de réponse (file de demi-connexions pleine). Pilier CIA : **disponibilité**.
Parade serveur : **syncookies** (`net.ipv4.tcp_syncookies=1`), ou pare-feu rate-limitant les SYN.

## Partie D — Juice Shop v20.3.0 en **mode CTF**

L'instance d'examen tourne avec `NODE_ENV=ctf` + `CTF_KEY=<clé de session>` (voir `lab/docker-compose.yml`) :
chaque défi résolu affiche un **code unique** = `HMAC_SHA1(CTF_KEY, nom du défi)` — vérifié dans le code
source (`lib/utils.ts → ctfFlag()`, `lib/challengeUtils.ts`). Le script `lab/juice_ctf_codes.py` calcule
les codes attendus pour la clé de la session → à recopier dans la copie prof **avant** l'examen.

Bonus anti-triche du mode CTF : les **indices du score board sont masqués** et le lien GitHub (qui mène
aux solutions) aussi. Un défi résolu reste re-cliquable depuis le score board si l'étudiant a fermé la
notification trop vite — prévoir ça dans une note de sujet n'est donc pas nécessaire.

- **D1 :** `POST /rest/user/login`, e-mail `admin@juice-sh.op'--` (ou `' OR 1=1 --`) → réponse 200 +
  jeton admin ; défi **« Login Admin »** (`loginAdminChallenge`). Mécanisme : la saisie ferme la chaîne
  SQL et commente le test du mot de passe. Défense : requêtes paramétrées (+ ORM), compte SQL à
  privilèges minimaux.
- **D2 (au choix) :**
  - **« Manipulate Basket »** (`basketManipulateChallenge`) — déposer un produit dans le panier d'un
    autre client : `POST /api/BasketItems` avec `BasketId` dupliqué (HPP, vu au TP5) ou `BasketId` d'un
    autre + `ProductId`. Défense : contrôle serveur de la propriété + rejet des paramètres dupliqués.
  - **« Payback Time »** (`negativeOrderChallenge`) — `POST /api/BasketItems` avec `"quantity": -100`
    → total négatif, puis checkout. Défense : validation serveur des invariants métier (quantité ≥ 1).

⚠️ Le code est calculé sur le **nom affiché** du défi (« Login Admin », pas `loginAdminChallenge`) —
le script le fait correctement ; si un jour tu passes à une autre version de l'image, relance le script
et re-vérifie une fois contre la notification affichée.

## QCM — réponses

1-b · 2-a · 3-b · 4-b · 5-b · 6-a

## Points de vigilance pendant la session

- Étudiant qui scande `172.17.0.1` (ponts Docker) : légitime, pas de pénalité — mais `.1` n'est pas une cible à mettre sur la carte.
- MySQL/Samba mettent ~90 s au premier démarrage : lancer le compose **avant** l'arrivée des étudiants.
- Si un étudiant bloque sur Redis : indice autorisé « les 1000 ports par défaut de nmap » (compte comme aide, −0 si répété).
