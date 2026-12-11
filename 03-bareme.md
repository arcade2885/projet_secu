# 03 — Barème, couverture et choix de conception

## Mapping : parties ↔ séances ↔ objectifs du cours

Chaque TP du cours se termine par une section « Pour l'examen » ; l'examen la reprend mot pour mot.

| Partie | Séances | Objectifs d'examen couverts (textes des TPs) | Points |
|---|---|---|---|
| A — OSINT | TP1 | passif vs actif ; ce qu'un fichier révèle sans qu'on le voie (métadonnées) ; encoder ≠ chiffrer ; assemblage en profil de la cible | /3 |
| B — Recon active | TP2 | host discovery, TCP/UDP, service/version et **limites du scan** ; invité vs compte fourni vs secret exposé ; protection adaptée + vérification sans casser l'usage | /4 |
| C — Captures | TP3 | pourquoi ARP/DNS/TCP « croient ce qu'on leur dit » ; lire une trace en clair ; une parade par attaque ; triade CIA (l'examen vise le **défenseur**, cohérent avec le bonus Cap ou Pcap) | /4 |
| D — Web | TP4 + TP5 | injection : la saisie change le sens de la requête → paramétrage ; contrôle d'accès : l'ID client ne prouve rien → deny by default | /4 |
| QCM + synthèse | toutes (dont concepts TP6) | SUID, encodage, demi-connexions… ; prioriser et justifier une correction | /5 |

**Exigence du projet : ≥ 3 séances → 5 couvertes (+ concepts de la 6ᵉ en QCM).**

### Pourquoi TP6 n'est pas une partie pratique

1. **Temps** : une chaîne exploitation + post-exploitation validée (CVE → shell → pivot → SUID)
   consommerait déjà l'heure ; avec 4 autres parties, c'est irréaliste en 2 h.
2. **Environnement** : son labo ajoute Metasploit et plusieurs conteneurs lourds à la VM d'examen —
   contre le principe « VM minimale, tout pré-tiré ».
3. **Équité** : sa difficulté est très discontinue (un blocage = 0) ; en QCM + synthèse, ses notions
   (SUID, segmentation/pivot) sont quand même évaluées.

## Grille détaillée

| Question | Attendu | Points |
|---|---|---|
| A1 | 5 trouvailles sourcées dont ≥ 1 métadonnées et ≥ 1 « non destiné à l'être » ; colonne fuite correcte pour au moins 4/5 | /2 (0,3/trouvaille + 0,5 colonnes) |
| A2 | 3 lignes du profil **sourcées** ; adresse e-mail déduite du format publié | /1 |
| B1 | carte complète des 7 cibles (versions ou « non identifié » signalés) ; Redis = port hors sélection par défaut ; .14 LAN = service en UDP (SNMP) invisible au TCP | /1 |
| B2 ×2 | chaque constat : preuve **produite en séance** + condition d'accès exacte + risque réel + *ce que la preuve ne démontre pas* + protection vérifiable. La ligne « ce que la preuve ne démontre pas » est notée séparément (0,5) — c'est la compétence clé du cours | /1,5 chacun |
| C1 | attaque + 2 preuves avec valeurs + identifiants volés lus dans le flux + SSH/TLS + parade (DAI/switch sécurisé ou chiffrement) | /1,5 |
| C2 | attaque + answer falsifiée et TTL anormal cités + durée = TTL + parade (DNSSEC/validation, TTL bas) | /1,25 |
| C3 | flood + « SYN sans ACK en masse / sources usurpées » + disponibilité + **syncookies** (ou pare-feu de rate-limiting) | /1,25 |
| D1 | code de défi + phrase mécanisme (fermeture de chaîne/commentaire SQL) + défense paramétrage | /2 |
| D2 | idem pour IDOR (`bid`) ou quantité négative (validation serveur des invariants) | /2 |
| QCM | 0,5 par bonne réponse (6 questions), pas de point négatif | /3 |
| Synthèse | hiérarchise à partir **de ses constats** (1) + donne une vérification non cassante (1) | /2 |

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
4. Alterner les deux choix de D2 entre salles (Manipulate Basket vs Payback Time).

## Méthodologie des QCM

Les items suivent le format validé par la recherche en évaluation en cybersécurité — le framework
**CCA (Cybersecurity Curriculum Assessment**, Sherman et al., best paper CSE 2021) : un scénario court,
une racine de question, une seule meilleure réponse parmi des distracteurs représentant des
conceptions erronées connues (« base64 = chiffrement », « filtrer les apostrophes contre SQLi »).
C'est aussi le format utilisé par les inventaires de concepts (CCI) dont le cours s'inspire.
