# 03 — Barème, couverture et choix de conception

## Mapping : parties ↔ séances ↔ objectifs du cours

Chaque TP du cours se termine par une section « Pour l'examen » ; l'examen la reprend mot pour mot.

| Partie | Séances | Objectifs d'examen couverts (textes des TPs) | Points |
|---|---|---|---|
| A — OSINT | TP1 | passif vs actif ; ce qu'un fichier révèle sans qu'on le voie (métadonnées) ; encoder ≠ chiffrer ; assemblage en profil de la cible | /4 |
| B — Recon active | TP2 | host discovery, TCP/UDP, service/version et **limites du scan** ; invité vs compte fourni vs secret exposé ; protection adaptée + vérification sans casser l'usage | /5 |
| C — Captures | TP3 | pourquoi ARP/TCP « croient ce qu'on leur dit » ; lire une trace en clair ; une parade par attaque ; triade CIA (l'examen vise le **défenseur**, cohérent avec le bonus Cap ou Pcap) | /4 |
| D — Web | TP4 (+ TP5 en bonus) | injection : la saisie change le sens de la requête → paramétrage ; (bonus) contrôle d'accès : l'ID client ne prouve rien → deny by default | /3 (+ bonus) |
| Synthèse | toutes | prioriser et justifier une correction | /4 |

**Exigence du projet : ≥ 3 séances → TP1 à TP4 couvertes en noté (A, B, C, D1), TP5 (contrôle d'accès)
visé par le bonus de D, synthèse transversale.**

### Pourquoi TP6 n'est pas une partie pratique

1. **Temps** : une chaîne exploitation + post-exploitation validée (CVE → shell → pivot → SUID)
   consommerait déjà l'heure ; avec 4 autres parties, c'est irréaliste en 2 h.
2. **Environnement** : son labo ajoute Metasploit et plusieurs conteneurs lourds à la VM d'examen —
   contre le principe « VM minimale, tout pré-tiré ».
3. **Équité** : sa difficulté est très discontinue (un blocage = 0) ; exclue du noté, elle ne
   déséquilibre pas le /20.

## Grille détaillée

| Question | Attendu | Points |
|---|---|---|
| A1 | 4 trouvailles sourcées dont ≥ 1 métadonnées et ≥ 1 « non destiné à l'être » ; colonne fuite correcte pour au moins 3/4 | /3 (0,5/trouvaille + 1 colonne) |
| A2 | 3 lignes du profil **sourcées** ; adresse e-mail déduite du format publié | /1 |
| B1 | carte complète des 7 cibles (versions ou « non identifié » signalés) ; Redis = port hors sélection par défaut ; .14 LAN = service en UDP (SNMP) invisible au TCP | /1,5 (carte 1 + deux explications 0,25 chacune) |
| B2 | **un** constat (chaîne SMB → MySQL) : preuve **produite en séance** + condition d'accès exacte + risque réel + *ce que la preuve ne démontre pas* + protection vérifiable. La ligne « ce que la preuve ne démontre pas » est notée séparément (0,5) — c'est la compétence clé du cours | /3,5 (preuve 1 · condition 0,5 · risque 0,5 · limite 0,5 · protection 1) |
| C1 | attaque + 2 preuves avec valeurs + identifiants volés lus dans le flux + SSH/TLS + parade (DAI/switch sécurisé ou chiffrement) | /2 |
| C2 | flood + « SYN sans ACK en masse / sources usurpées » + disponibilité + **syncookies** (ou pare-feu de rate-limiting) | /2 |
| D1 | code de défi + phrase mécanisme (fermeture de chaîne/commentaire SQL) + défense paramétrage | /3 (1 + 1 + 1) |
| Bonus | idem pour IDOR (`bid`) ou quantité négative (validation serveur des invariants) — **sans influence sur le /20** | +1 |
| Synthèse | hiérarchise à partir **de ses constats** (2) + donne une vérification non cassante par priorité (2) | /4 |

**Règles de correction :** ne pas retirer de points pour la syntaxe d'une commande (le cours dit
« pas à apprendre par cœur ») ; exiger en revanche que la preuve soit **l'output réel** obtenu pendant
l'examen. Une réponse recopiée d'un TP sans preuve produite aujourd'hui = moitié des points au mieux.

## Variantes anti-recyclage (à générer avant chaque session d'examen)

1. **`EXAM_CTF_KEY` nouvelle à chaque session** (partie D) : les codes de défi sont des
   `HMAC_SHA1(CTF_KEY, nom)` → une clé fraîche change tous les codes sans rien modifier d'autre ;
   recopier la sortie de `lab/juice_ctf_codes.py` dans la copie prof. Le mode CTF masque aussi les
   indices du score board et le lien vers les solutions GitHub.
2. `make_pcaps.py --seed N` : change les IP/MAC/adresses e-mail et le mot de passe volé des PCAP
   → rien ne peut être récité d'un camarade. Consigner le seed utilisé dans la copie du prof.
3. **Optionnel, à la main** : éditer avant session la copie du site ACME (`cibles/site/`, puis
   `docker compose restart acme-site`) : dates du salon, nom du comptable, jetons `ACME{…}`
   différents — les questions sont génériques, seule la réponse change. `check-corrige.sh` vérifie
   le profil A2 par rôle et reste vert quelle que soit l'édition.