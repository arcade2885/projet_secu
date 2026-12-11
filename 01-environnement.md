# 01 — Environnement de l'examen : VM, images, pare-feu

*(Cette section est la tête du rendu exigée par l'énoncé du projet.)*

## 1. Images Docker de la VM d'examen

Pré-tirées **avant** le confinement réseau (l'examen se déroule sans Internet). Tags épinglés =
mêmes versions que les TPs, donc zéro surprise pour l'étudiant et corrigés stables. Les fichiers
de configuration des cibles TP1/TP2 sont embarqués dans `lab/cibles/` (copies conformes des
dossiers validés en TP) : le dépôt cloné suffit à lui seul à faire tourner tout l'examen.

| Image | Taille ≈ | Rôle dans l'examen | Origine |
|---|---|---|---|
| `nginx:alpine` | ~ 40 Mo | Partie A — copie locale du site ACME (port 8080) | TP1 |
| `httpd:2.4.69` | ~ 35 Mo | Partie B — serveur web DMZ `172.21.0.10` | TP2 |
| `redis:7.4.11` | ~ 120 Mo | Partie B — Redis sans auth `172.21.0.13` | TP2 |
| `alpine:3.22` | ~ 8 Mo | Partie B — hôte « discret » `172.21.0.14` (nuance découverte) | TP2 |
| `mysql:8.0.43` | ~ 600 Mo | Partie B — base RH `172.22.0.12` (+ secret system_config) | TP2 |
| `tandrup/snmpsim:v0.4` | ~ 150 Mo | Partie B — faux routeur SNMP `172.22.0.14` (UDP/161) | TP2 |
| `tp2-acme-ssh:latest` *(build)* | ~ 200 Mo | Partie B — OpenSSH DMZ `172.21.0.11` | build `lab/cibles/ssh` |
| `tp2-acme-smb:20261020` *(build)* | ~ 300 Mo | Partie B — Samba `172.22.0.13` (public invité + staff) | build `lab/cibles/smb` |
| `bkimminich/juice-shop:v20.3.0` | ~ 950 Mo | Partie D — site e-commerce à auditer (port 3000) | TP4/TP5 |

Total ≈ **2,4 Go**. Préparation prof :

```bash
# Clé factice : nécessaire juste pour l'interpolation du compose, jamais embarquée dans les images.
# ssh/smb se construisent depuis ./cibles (pas d'image registre) → pull limité aux autres services.
cd lab && EXAM_CTF_KEY="prep-pull-only" docker compose build --pull ssh smb && \
    EXAM_CTF_KEY="prep-pull-only" docker compose pull acme-site web redis silent db snmp juice
python3 make_pcaps.py                        # génère lab/captures/*.pcap (scapy nécessaire une fois)
searchsploit -u                              # base exploit-db hors ligne (partie B, optionnelle)
export EXAM_CTF_KEY="$(openssl rand -hex 16)"   # clé CTF de la session → partie D (voir README)
python3 juice_ctf_codes.py                   # codes attendus des défis pour la copie prof
```

**Images volontairement absentes :** celles des labs SEED du TP3 (~1,5 Go — la partie C analyse des
PCAP, elle n'exécute aucune attaque), Metasploit et `metasploitable` (TP6 hors examen), SET (le
clonage de portail ne s'évalue pas sans victime ni réseau).

## 2. Programmes installés dans la VM d'examen

**Choix d'architecture : Kali standard + script de préparation + snapshot — pas de VM custom.**
Justifications : tous les outils ci-dessous sont dans les dépôts Kali, et l'environnement reste
exactement celui des TP (zéro surprise pour l'étudiant) ; une image sur mesure ajouterait de la
maintenance sans bénéfice pédagogique. Ce qui fait « la VM d'examen », c'est son état préparé,
pas sa base : lancer `lab/prep-vm.sh` une fois avec Internet (installe les paquets, tire ~2,4 Go
d'images, génère les PCAP, met à jour exploit-db), vérifier que les 4 parties fonctionnent, puis
prendre un snapshot « examen-base ». Chaque session repart de ce snapshot, et le prof régénère
les variantes de session (seed + clé CTF).

Tout est déjà utilisé en TP — l'examen n'introduit aucun outil nouveau.

| Objectif | Paquets / commandes | Partie |
|---|---|---|
| Labo conteneurs | `docker.io` + plugin `docker compose` (binaire officiel — absent des dépôts Kali, posé par `prep-vm.sh`) | Toutes |
| Scan réseau | `nmap` (avec scripts NSE), `redis-tools` (`redis-cli`) | B |
| Énumération services | `smbclient`, client MySQL/MariaDB, `snmp` + `snmpwalk` | B |
| Analyse de captures | `wireshark`, `tshark` | C |
| OSINT / fichiers | `libimage-exiftool-perl` (`exiftool`), `binwalk`, `zbar-tools` (`zbarimg`), `file`, `strings`, `base64`, navigateur (`Ctrl+U`) | A |
| Web | `burpsuite` (Community), `curl` | D |
| Recherche vulnérabilités hors ligne | `searchsploit` (base mise à jour par `searchsploit -u` avant l'examen) | B (bonus) |
| Cadeaux hash (bonus) | `john` | D (bonus) |

Inutiles et donc absents : `setoolkit`, Metasploit, outils d'attaque live ARP/DNS/TCP du TP3.

Un réglage propre au labo est posé dans `~/.my.cnf` par `prep-vm.sh` (et reposé à chaque session par
`make_session.sh`) depuis `lab/conf/my.cnf` : MySQL 8.0 présente un certificat **auto-signé** que le
client MariaDB de Kali vérifie par défaut, d'où `ERROR 2026 … self-signed certificate in certificate
chain` et une base RH illisible depuis la VM. La ligne `ssl-verify-server-cert=0` lève cette
vérification pour ce réseau Docker isolé — en production on signerait le certificat par une CA interne
au lieu d'éteindre la vérification (bon point à défendre à l'entretien).

Deux pièges de ports à connaître, signalés dans `04-aide-memoire-commandes.md` : **Burp Suite écoute par
défaut sur `127.0.0.1:8080`, le port déjà pris par le site ACME** (l'étudiant doit déplacer son listener,
p. ex. `8090`) ; et le port de Juice Shop est `3000`. Le site ACME occupe `8080` parce que c'est le port
historique des TPs — le changer casserait les notes de cours des étudiants.

`04-aide-memoire-commandes.md` est l'aide-mémoire « commandes à connaître » : **remis en début de séance**
(mention fait à la ligne « Documents » du sujet). Il ne donne que la syntaxe et la méthode — aucune valeur du
labo (ni IP de cible, ni identifiant, ni nom de fichier à télécharger, ni jeton) et aucune conclusion toute
faite : les questions du sujet restent donc à traiter par l'étudiant. Ce choix impose une règle d'écriture :
**rien de ce qui est découvert dans le labo ne peut être nommé dans le document** (ni `siege.jpg`, ni `/files/`,
ni « deux MAC différentes ») — à respecter si le document est complété plus tard.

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

Mise en œuvre — **le confinement ne doit pas dépendre de la VM** : les étudiants y ont `sudo`,
ils pourraient effacer des règles iptables posées à l'intérieur. La barrière réelle est donc
**externe au système invité**, dans cet ordre :

1. **Aucun adaptateur Internet sur la VM pendant l'examen** (VirtualBox : adaptateur 1 en
   « Réseau interne » ou débranché). Tout le labo tourne en boucle locale et bridges Docker
   internes à la VM — une carte réseau sortante n'est *utilitaire pour rien*, son absence est donc
   gratuite et non contournable depuis l'invité.
2. En complément (étudiants sans `sudo`, ou VM avec adaptateur ponté) : les règles sur l'hôte de salle.

```bash
# Sur la VM ou l'hôte de salle — ceinture + bretelles, cf. point 1 ci-dessus
sudo iptables -P FORWARD DROP
sudo iptables -A INPUT  -i br-+ -j ACCEPT        # bridges Docker du labo
sudo iptables -A OUTPUT -d 127.0.0.0/8,172.21.0.0/16,172.22.0.0/16 -j ACCEPT
sudo iptables -A OUTPUT -p udp --dport 53 -j DROP # pas de DNS de secours
sudo iptables -A OUTPUT -j DROP
```

*(Le seul assouplissement défendable : NTP pour l'horloge — inutile ici, les horodatages des traces
n'appartiennent pas à la notation.)*

## 4. Distribution du projet aux étudiants (sans Internet)

Le pare-feu bloque **Internet** (sorties WAN), pas le réseau local du labo : récupérer le dépôt
d'examen ne demande donc aucun site autorisé — la liste du §3 reste vide. Trois modes, par ordre
de préférence :

1. **Projet déjà présent dans la VM (mode nominal)** — `git clone` du dépôt **directement dans la
   VM Kali pendant la préparation**, tant qu'elle a encore Internet (le pare-feu ne s'applique que
   pendant l'examen), puis snapshot « examen-base ». En début de session les étudiants n'ont rien à
   récupérer ; les variantes se régénèrent en local (`make_pcaps.py --seed N` + `EXAM_CTF_KEY`),
   sans réseau. (À défaut de connexion sur la VM : copie du dossier par clé USB ou dossier partagé.)
2. **Serveur git local sur le LAN** — solution si l'examen était déployé à l'échelle de la salle
   (un dépôt par groupe avec ses variantes, clonable en début de session) :
   ```bash
   # Machine du prof (dépôts dans /srv/git ; VMs et prof sur le même « réseau interne » VirtualBox) :
   git daemon --reuseaddr --base-path=/srv/git --export-all --enable=receive-pack &
   # Côté étudiant :
   git clone git://<IP-du-prof>/projet-examen.git    # push possible pour le rendu (receive-pack)
   ```
   `git daemon` est fourni par le paquet `git` ; seul le port 9418 doit être ouvert **entre machines
   du labo** (jamais vers l'extérieur). Variante avec interface web et comptes : conteneur `gitea/gitea`.
3. **Bundle git hors-ligne** — sans LAN fiable : sur une machine connectée,
   `git bundle create examen.bundle --all`, transfert par clé USB ou dossier partagé VirtualBox,
   puis côté VM `git clone /chemin/examen.bundle projet-examen`. Un bundle contient tout l'historique.

Dans les trois cas le contrôle d'étanchéité reste valable : `curl -m 5 https://example.com` doit
échouer — un serveur git local n'est pas un site Internet.

## 5. Espace de travail des étudiants et chaîne de la partie B

**Trois dossiers créés par `make_session.sh`**, parce que le sujet y renvoie les étudiants (captures à
analyser, document autorisé, rendu à déposer), **plus le clone du dépôt** dans lequel ils travaillent :

| Emplacement | Contenu | Vérifié par |
|---|---|---|
| `~/examen/captures/` | les **2 PCAP de la session** (recopiés depuis `lab/captures/`, anciens fichiers supprimés) | `check-examen.sh` §7 (exige 2 fichiers) |
| `~/examen/04-aide-memoire-commandes.md` | l'aide-mémoire autorisé (aucune valeur du labo), déposé à chaque session | `check-examen.sh` §7 |
| `~/examen-rendu/` | vide — l'étudiant y écrit sa feuille + ses captures, le prof le collecte en fin de séance | `check-examen.sh` §7 |
| `~/projet_secu/` (le clone) | l'énoncé et tout ce qui fait tourner le labo, **nettoyé de tout ce qui est réservé au prof, `.git` compris** (étape 5/5) — cf. §6 | contrôles intégrés à `clean-pour-etudiants.sh` |

**Le constat de B2 (chaîne SMB → MySQL) est entièrement découvrable** (aucun identifiant à distribuer) :
`cibles/smb/public/it-migration-note.txt` — note de migration « laissée ici par erreur » sur le partage
accessible en invité — donne le compte applicatif RH `hrapp`, **lecture seule** (`GRANT SELECT`), qui permet
de lire `employees.system_config` et son mot de passe de sauvegarde en clair. Le compte est créé dans
`cibles/db/init.sql` ; les deux fichiers forment une seule source (le mot de passe doit y être identique —
`check-corrige.sh` le vérifie en refaisant la chaîne complète, partage → base).

> ⚠️ `init.sql` n'est appliqué que **à la création du volume** MySQL. Si la base tourne depuis avant cet
> ajout : `docker compose down -v && docker compose up -d` (mêmes paramètres) — sinon le compte est refusé
> et `check-examen.sh`/`check-corrige.sh` le signalent explicitement.

Le partage `staff` reste **protégé** (`guest ok = no`) : la note est volontairement sur le partage *public*,
et `check-examen.sh` échoue si `staff` devient lisible sans identifiant (sinon deux chemins mènent au secret).

## 6. Secret du corrigé dans la VM : risque accepté et compensations

**Décision d'exploitation : les étudiants travaillent sur le compte `kali`, avec `sudo`** (même poste, mêmes
droits qu'en TP — zéro surprise, et le confinement réseau reste assuré par l'absence d'adaptateur Internet,
cf. §3). Conséquence assumée : **le secret technique est impossible** sur ce poste. Un étudiant qui le veut
lit `lab/cibles/db/init.sql` (`backup_pw`, mot de passe root), `lab/make_pcaps.py` (réponses des deux PCAP)
et, plus simple encore, interroge l'instance elle-même :

```bash
docker inspect examen-juice | grep EXAM_CTF_KEY          # codes CTF de la partie D recalculables
docker exec examen-db mysql -uroot -penumR0ot -e 'select * from employees.system_config'   # secret B2
```

Le `chmod 600` des fiches de session n'est donc **pas** une barrière contre l'étudiant (même compte) : c'est
un garde-fou contre l'oubli. Ce qui tient lieu de dispositif, et s'assume à l'entretien :

1. **Le barème note la chaîne de preuve, pas la valeur.** Chaque question exige la *commande de découverte*,
   la *condition d'accès* et « ce que la preuve ne démontre pas ». Recopier `BaK-2024-c0ld!` sans avoir fait
   le chemin partage public → compte applicatif → base ne rapporte presque rien : la réponse lue ne peut pas
   produire les rubriques.
2. **Tout tourne à chaque session** (seed des PCAP, clé CTF de la partie D ; variante manuelle du site en option) : recycler
   la copie d'un autre groupe ou d'une année précédente est inopérant — les valeurs attendues ne sont plus les
   mêmes, et `check-corrige.sh --seed N` le prouve en 30 secondes.
3. **Contrôle oral (10-15 min)** : l'étudiant doit rejouer chez lui deux commandes de sa copie et expliquer
   une recommandation. C'est la vérification réelle du travail, la VM n'étant pas un environnement de confiance.
4. **Fiche de session hors de la VM** : imprimée ou déplacée sur support amovible dès la fin de `make_session.sh`
   (elle contient les codes CTF et les réponses PCAP de CETTE session). L'étape 5/5 la déplace déjà dans
   `~/examen-fiches/` avant de nettoyer le dépôt — mais un compte sudo y accède encore, donc l'impression ou le
   support amovible restent nécessaires avant l'arrivée des étudiants.
5. **Restauration documentée** : avec `docker`, un étudiant peut redémarrer les cibles et perdre le mode CTF.
   La fiche donne la commande exacte de remise en état (`export EXAM_CTF_KEY="…" && docker compose up -d`),
   donc l'incident est neutre pour la notation.
6. **Le clone lui-même est nettoyé, `.git` supprimé** : l'étape 5/5 de `make_session.sh` appelle
   `clean-pour-etudiants.sh`, qui efface dans `~/projet_secu` le corrigé, le barème, les docs de montage, les
   scripts d'audit et les générateurs — **et le dossier `.git`**, dont l'historique rendrait chaque version du
   corrigé accessible (`git show HEAD~1:solution/corrige.md`). Les étudiants n'ont qu'un seul dossier, celui
   reçu par `git clone`, et les réponses ne sont plus atteignables par simple lecture : il faut `sudo` ou
   `docker`, que le sujet ne demande pas (l'environnement est démarré par le prof, et la garde `${EXAM_CTF_KEY}`
   du `docker-compose.yml` empêche un étudiant de relancer les cibles avec une clé au hasard). Contrepartie
   assumée : ce poste ne prépare plus de session — on restaurera l'archive prof ou l'instantané.

*Variante durcie, non retenue (coût/bénéfice)* : un compte étudiant sans `sudo`, avec `nmap` autorisé seul
(`sudoers`) et les dossiers du sujet déposés chez lui — `make_session.sh --home /home/etudiant` le fait déjà,
et une ligne sudoers suffit pour les scans. Elle rendrait les fichiers-réponses réellement inaccessibles, au
prix d'un compte de plus à préparer dans l'instantané et d'une dépendance totale au retrait de la carte réseau.

