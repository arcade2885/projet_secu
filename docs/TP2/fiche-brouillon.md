# TP2 — Fiche de surface d'attaque d'ACME

Nom / identifiant : ⬜ VOTRE NOM — matricule XXXXX
Date : 21 octobre 2026 (scans) — fiche complétée depuis les traces conservées
Position d'observation : Kali, hôte des deux réseaux Docker du labo.

> **BROUILLON pré-rempli** à partir de tes vrais outputs (`scan-dmz.txt`, `scan-lan.txt`,
> `scan-redis.txt` + captures d'hôtes). Les lignes ⬜ sont les commandes à (re)lancer en séance :
> recopie **ta** sortie, ne recopie pas les valeurs attendues sans les avoir vues.

## Carte observée

| IP | Ports et protocoles testés | Services / versions identifiées | Limites / vérifications restantes |
|---|---|---|---|
| 172.21.0.10 (DMZ) | TCP top-1000 (`-sV`) | **80/tcp — Apache httpd 2.4.69 (Unix)** — serveur web vitrine | UDP non testé ; pas de `/` profond ni de CVE cherchée sur cette version (2.4.69 est actuelle) |
| 172.21.0.11 (DMZ) | TCP top-1000 (`-sV`) | **22/tcp — OpenSSH 8.9p1 Ubuntu 3ubuntu0.18** (Linux) | aucune authentification testée ; `-sC` (scripts NSE) pas encore fait ⬜ |
| 172.21.0.13 (DMZ) | top-1000 **puis 6379 explicite** (`-p6379 -sV`) | **6379/tcp — Redis key-value store 7.4.11** | le scan par défaut ne l'avait PAS trouvé (« 1000 ports fermés ») → la limite du scan explique la 1ʳᵉ erreur ; `redis-info` pas encore lancé ⬜ |
| 172.21.0.14 (DMZ) | TCP top-1000 (`-sV`) + hôte up au ping | **aucun service trouvé** — hôte « discret » | vivant ≠ sans service : UDP et ports hors top-1000 non testés |
| 172.22.0.12 (LAN) | TCP top-1000 (`-sV`) | **3306/tcp — MySQL 8.0.43** — base RH/finance | accès à la base non encore testé ⬜ (mission 2b, avec le compte fourni par ACME) |
| 172.22.0.13 (LAN) | TCP top-1000 (`-sV`) | **139/tcp + 445/tcp — Samba smbd 4** — partages SMB | contenu des partages non encore énuméré ⬜ (mission 2a, invité vs compte) |
| 172.22.0.14 (LAN) | TCP top-1000 : rien | **à confirmer en UDP/161 — SNMP** (équipement simulé) ⬜ `sudo nmap -sU -sV -p161 172.22.0.14` | le scan TCP ne voit pas SNMP (UDP) → 2ᵉ limite de méthode ; profil à relever avec `snmpwalk` ⬜ |

Les passerelles `.1` des deux segments sont des interfaces de Kali, exclues des sept cibles.

**Deux limites de scan démontrées par mes propres outputs :** un service réel (Redis) absent du
scan par défaut ; un service UDP (SNMP) invisible au TCP. « Hôte vivant + aucun port trouvé » ne
veut donc pas dire « sans service ».

## Constat 1 — Redis exposé sur le segment DMZ, sans protection applicative visible

- Observation et preuve : `nmap -sV -p6379 172.21.0.13` → `6379/tcp open redis Redis key-value store
  7.4.11` (fichier `scan-redis.txt`). Confirmation « sans mot de passe » à produire ⬜ :
  `redis-cli -h 172.21.0.13 INFO server | head` ou `nmap -p6379 --script redis-info 172.21.0.13`.
- Condition d'accès : **aucune** côté applicatif attendue — il suffit d'être sur le segment DMZ
  (pas de compte, pas de secret). À confirmer par la commande ci-dessus.
- Risque / information réellement accessible : lecture/écriture des clés en mémoire ; selon la
  config, écriture de fichiers (cron, modules) → possible prise de contrôle du service.
- Ce que ma preuve ne démontre **pas** : le scan seul ne prouve pas l'absence d'`requirepass` ni
  qu'une commande a réussi — tant que je n'ai pas exécuté `redis-cli INFO`, c'est une exposition,
  pas un accès prouvé. *(Ne pas écrire « j'ai lu ses données » sans la capture.)*
- Protection proposée et vérification attendue : `requirepass` + `bind` sur l'interface interne +
  filtrage entre zones (Redis n'a rien à faire exposé en DMZ). Vérifier : de Kali, `redis-cli INFO`
  renvoie `NOAUTH` / connexion refusée ; **l'usage légitime** (l'app qui utilise Redis depuis son
  propre segment) continue de fonctionner avec le mot de passe.

## Constat 2 — Secret de sauvegarde réutilisé, lisible dans deux sources distinctes ⬜ (à prouver en séance)

- Observation et preuve : le partage SMB **public** (accessible en invité) mentionne le compte de
  service `adminservice` utilisé pour les backups nocturnes (`policy.txt`) ; la table MySQL
  `system_config` contient ce même compte et son **mot de passe en clair**. Commandes à relancer :
  ```bash
  smbclient //172.22.0.13/public -U '%' -N -c 'ls; get policy.txt -'
  mysql -h 172.22.0.12 -u root -p'<mot de passe fourni par ACME>' --skip-ssl \
    -e "select * from employees.system_config;"
  ```
  Recopier dans la fiche les valeurs vues dans **ta** sortie (`backup_user`, `backup_pw`).
- Condition d'accès : SMB public = **invité**, sans compte ; MySQL = **compte root fourni par ACME**
  pour l'audit (changement de rôle explicite — ce n'est pas un accès invité).
- Risque / information réellement accessible : réutilisation du secret — le même mot de passe sert
  au compte de backup `adminservice` et se traîne dans la base ; un lecteur de la config peut
  tenter de se connecter au compte de sauvegarde (qui tourne probablement avec des droits élevés).
- Ce que ma preuve ne démontre pas : je n'ai **pas** testé ce mot de passe sur le service de backup
  ni sur SSH — lien entre les deux sources = forte présomption d'usage, pas compromission prouvée.
- Protection proposée et vérification attendue : sortir le secret de la table (coffre/gestionnaire
  de secrets), le **rotater**, limiter MySQL au seul segment LAN (bind + pare-feu). Vérifier :
  `select` ne renvoie plus le secret ; depuis la DMZ, `mysql -h 172.22.0.12` n'aboutit plus ;
  l'app qui se connecte à la base depuis le LAN fonctionne toujours.

## Synthèse

À corriger en premier : **Redis** — seul service exposé sans aucune protection applicative sur un
segment « exposé » (DMZ) ; une seule connexion réseau suffit, là où les autres constats exigent un
compte ou un accès interne. Ensuite le filtrage entre zones, qui rendrait MySQL/SMB inatteignables
depuis la DMZ tout en préservant les usages légitimes LAN↔LAN.

## Traces conservées

- Sorties Nmap : `scan-dmz.txt`, `scan-lan.txt`, `scan-redis.txt` (dossier `traces/` de ce TP).
- PCAP et paquet commenté : ⬜ `reseau.pcapng` (mission 2d — tshark sur le bridge 172.22.0.0/24,
  montrer un SYN du scan 445 + la community SNMP `public` en clair dans un paquet).
- Preuve pour Moodle : ⬜ capture + commande + une phrase, **avec le matricule visible**
  (`echo "TP2 - MON_MATRICULE"` juste avant de rejouer la commande retenue — par exemple le
  `nmap -p6379` du constat 1).
