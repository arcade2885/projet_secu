# Projet — Concevoir l'examen du cours « Sécurité des réseaux »

Examen **2 h, sans Internet**, individuel, couvrant **5 séances de TP** (TP1 OSINT, TP2 recon active,
TP3 attaques réseau, TP4 injections web, TP5 contrôle d'accès). Conçu pour tourner à 100 % en local :
**le pare-feu n'autorise aucun site sortant** — choix assumé et justifié dans `01-environnement.md`.

## Scénario de l'examen (vue d'ensemble)

> « ACME-BE t'embauche comme junior en sécurité. La semaine a été mauvaise : la direction s'inquiète
> de son exposition publique, le réseau interne doit être audité, trois captures ont été relevées sur
> le switch pendant un incident, et le nouveau site e-commerce doit être testé avant ouverture. »

| Partie | Séance couverte | Ce que l'étudiant fait | Temps | Points |
|---|---|---|---|---|
| **A — Exposition OSINT** | TP1 | Analyse la copie locale du site ACME (hors ligne) : trouvailles sourcées, profil de la cible | 20 min | 3 |
| **B — Surface d'attaque** | TP2 | Scanne les segments `172.21/22`, complète une carte, rédige 2 constats au format preuve/condition/risque/recommandation | 30 min | 4 |
| **C — L'incident vu par le défenseur** | TP3 | Analyse 3 PCAP (ARP poisoning + Telnet volé · DNS spoofé · SYN flood) : identifier, prouver, défendre | 25 min | 4 |
| **D — Audit du site e-commerce** | TP4+TP5 | Juice Shop local : SQLi login + IDOR ou quantité négative → codes de défi comme preuve + phrases mécanisme/défense | 30 min | 4 |
| **QCM + synthèse** | toutes | 8 QCM théoriques + priorisation « quoi corriger en premier » | 15 min | 5 (QCM 4 + synthèse 1) |

**Total : /20.** TP6 est volontairement exclu (justification dans `03-bareme.md`).

## Contenu du dossier

```
project_examen/
├── README.md                  ← ce fichier
├── 01-environnement.md        ← IMAGES VM + PROGRAMMES + PARE-FEU (la partie exigée en tête de rendu)
├── 02-sujet.md                ← le sujet distribué aux étudiants (autonome, prêt à imprimer)
├── 03-bareme.md               ← barème, grille, mapping séances ↔ objectifs ↔ missions
├── 04-aide-memoire-commandes.md ← commandes à connaître (remis pendant l'examen ; aucune valeur du labo)
├── clean-pour-etudiants.sh    ← produit une copie du dépôt sans rien de réservé au prof (à donner aux étudiants)
├── lab/
│   ├── docker-compose.yml     ← environnement d'examen complet et autonome (cibles TP embarquées)
│   ├── cibles/                ← copies conformes des cibles validées en TP1/TP2 (site, web, ssh, smb, db, snmp)
│   ├── prep-vm.sh             ← prépare la VM Kali UNE fois avant le snapshot « examen-base »
│   ├── make_session.sh        ← prépare UNE session : clé+seed+PCAP+up+audit+fiche prof+copie étudiante (réflexe du jour J)
│   ├── check-examen.sh        ← vérifie l'environnement complet (conteneurs, cibles, CTF, PCAP) → exit 0 = prêt
│   ├── check-corrige.sh       ← rejoue les questions A→D et vérifie que le corrigé est conforme au vivant
│   ├── make_variante.sh       ← fait tourner le site ACME (salon, comptable, CEO, jetons) + imprime les nouvelles réponses
│   ├── make_pcaps.py          ← génère les 3 PCAP de la partie C (à lancer une fois par le prof)
│   └── juice_ctf_codes.py     ← calcule les codes CTF de la session pour la copie prof (partie D)
└── solution/
    └── corrige.md             ← corrigé prof + points de contrôle + variantes anti-recyclage
```

## Démarrer l'environnement d'examen (prof ou test blanc)

VM neuve ? lancer d'abord `bash lab/prep-vm.sh` une fois avec Internet (paquets + plugin compose +
images + PCAP + exploit-db), vérifier les 4 parties, puis snapshot « examen-base » — cf. §2 de
`01-environnement.md`. Ensuite, **à chaque session, une seule commande** :

```bash
cd lab && bash make_session.sh      # clé CTF fraîche + seed aléatoire + PCAP + up -d
                                    # + attente MySQL/Samba + audit check-examen.sh + fiche prof
                                    # + copie du dépôt nettoyée dans ~/examen-etudiants (5/5)
cd lab && bash make_session.sh --locked   # idem + exige l'étanchéité (VM sans sortie Internet)
cd lab && bash make_session.sh --home /home/etudiant   # (facultatif) dossiers du sujet chez un compte étudiant dédié
cd lab && bash make_session.sh --vm-propre  # JOUR J : déplace la fiche hors du dépôt puis nettoie CE poste
```

`--locked` est le réflexe du jour J : la fiche n'est pas produite si la VM sort encore sur Internet
(sondes DNS et IP directe) — coupez l'adaptateur dans VirtualBox et relancez avec les mêmes paramètres.
La dernière étape (`5/5`) ne se déclenche **qu'après un audit vert** : `check-examen.sh` en échec fait
sortir le script avant la fiche et avant toute copie. Deux options pour y déroger : `--sans-clean`
(laisser le dépôt tel quel, utile en test) et `--copie /chemin` (autre destination que `~/examen-etudiants`).
`check-examen.sh` vérifie aussi désormais les **chaînes pédagogiques** (pas seulement « ça tourne ») : note
IT du partage public + compte `hrapp` admis, refus du partage `staff`, présence des 3 captures et de
l'aide-mémoire dans le dossier des étudiants.

Le montage retenu fait travailler les étudiants sur le compte `kali` (avec `sudo`) : le risque que les
fichiers-réponses du dépôt soient lisibles est **accepté et compensé** — c'est justifié en §6 de
`01-environnement.md` (barème sur la chaîne de preuve, rotation par session, contrôle oral).

Détail de ce que fait `make_session.sh` (utile à connaître pour l'entretien) :

```bash
# 1. Captures régénérées avec le seed de la session   → python3 make_pcaps.py --seed N --print-answers
cd lab                                        # racine du dépôt cloné, ex. ~/projet_secu/lab
python3 make_pcaps.py                         # → lab/captures/*.pcap
                                              # + les 3 PCAP sont copiés dans ~/examen/captures/,
                                              #   l'aide-mémoire autorisé dans ~/examen/,
                                              #   et ~/examen-rendu/ est créé (chemins cités par le sujet)

# 2. Lancer toutes les cibles (cibles TP embarquées dans lab/cibles + Juice Shop épinglé)
export EXAM_CTF_KEY="$(openssl rand -hex 16)"         # clé CTF de la SESSION (anti-recyclage, partie D)
docker compose up -d          # images déjà tirées par prep-vm.sh ; MySQL/Samba ~90 s au premier démarrage
python3 juice_ctf_codes.py    # codes attendus des défis → recopier dans la copie prof
docker compose ps             # tout doit être Up ; MySQL/Samba ~90 s au premier démarrage
bash check-examen.sh          # audit complet automatisé (conteneurs, cibles, CTF, PCAP) → « PRÊT »

# 3. Vérifier que l'examen est bien étanche (le pare-feu examen bloque tout sortant)
curl -m 5 https://example.com && echo "FUITRE — corriger le pare-feu" || echo "OK hors-ligne"

# 4. Copie du dépôt sans rien de prof, à donner aux étudiants   → étape 5/5 du script (après audit vert)
bash ../clean-pour-etudiants.sh --out ~/examen-etudiants --remplacer
```

### Faire tourner le site ACME d'une session à l'autre (`make_variante.sh`)

La partie A repose sur des valeurs (comptable, CEO, salon et ses dates, jour des paiements, jetons
`ACME{...}`). `make_variante.sh` les fait tourner, redémarre `acme-site`, **relit le site servi** et écrit
une `fiche-variance-*.txt` avec les nouvelles réponses attendues : plus rien à recopier à la main.

```bash
cd lab && bash make_variante.sh --seed 30483   # variante aléatoire + restart + vérification croisée
bash make_variante.sh --variant 3              # même variante, rejouable à l'identique
bash make_variante.sh --reset                  # revient au site d'origine (dépôt ou miroir)
```

Il ne touche **pas** aux réponses de la partie C (seed) ni aux codes CTF de la partie D (clé) : ce sont
deux axes d'anti-recyclage indépendants. `check-corrige.sh` vérifie le profil A2 par **rôle** (comptable /
jour de paiement / salon / CEO), donc il reste vert quelle que soit la variante, et affiche les valeurs de
la session en cours.

### Le second constat de B2 ne demande aucun identifiant à distribuer

La chaîne est entièrement découvrable dans le labo : partage SMB **public** (invité) → note IT laissée « par
erreur » (`cibles/smb/public/it-migration-note.txt`) → compte applicatif RH `hrapp`, **lecture seule**, créé
par `cibles/db/init.sql` → table `system_config` et son mot de passe de sauvegarde en clair.

> ⚠️ `init.sql` ne s'applique qu'à la **création** du volume MySQL. Après modification de ce fichier :
> `docker compose down -v && docker compose up -d` (mêmes paramètres). `check-examen.sh` et
> `check-corrige.sh` rejouent la chaîne complète et **lisent les droits** du compte (SELECT seul attendu —
> la vérification est elle-même non destructive).

### Vérifier que les réponses attendues sont justes (`check-corrige.sh`)

`check-examen.sh` prouve que l'environnement **tourne** ; `check-corrige.sh` va plus loin : il rejoue
les questions A→D et vérifie que chaque réponse du corrigé est bien **découvrable** dans l'instance
vivante (jetons OSINT, versions des bannières, secret MySQL en clair, preuves des trois PCAP, SQLi
admin de Juice Shop).

```bash
cd lab && bash check-corrige.sh --seed 30483    # seed = celui de la fiche session en cours
```

À lancer systématiquement après une retouche des cibles (le `--seed` de `make_variante.sh` le fait déjà) —
il dit immédiatement si une réponse attendue a disparu.
Avec `--seed N`, la comparaison des PCAP devient stricte : les identifiants volés dans les captures
doivent être ceux que le générateur produit pour ce seed (détecte un `captures/` non régénéré).
Sortie : « CORRIGÉ CONFORME » et code 0, sinon liste des divergences `[!!]`.

Le test de la partie D est **non destructif** par défaut : il confirme le point d'injection SQL du
login sans authentifier l'admin, car un vrai login marquerait le défi « Login Admin » comme résolu sur
l'instance (les étudiants ne verraient alors plus la notification avec leur code CTF). À faire une
seule fois si on veut la preuve complète : `bash check-corrige.sh --d1-live`, puis reconstruire Juice
Shop (`docker compose down && up -d` avec la même clé) avant de distribuer le sujet.

### Donner une copie du dépôt sans rien de réservé au prof (`clean-pour-etudiants.sh`)

Le dépôt porte le corrigé, le barème, les docs de montage et les générateurs de réponses : il ne doit pas
rester sous les yeux des étudiants. Le script en produit une copie allégée (sujet + aide-mémoire + tout ce
qu'il faut pour faire tourner le labo) puis **vérifie** qu'aucune valeur du corrigé ne subsiste dans les
documents conservés. **`make_session.sh` l'appelle tout seul en 5/5**, une fois l'audit vert : la copie se
retrouve dans `~/examen-etudiants`, écrasée à chaque nouvelle session (`--remplacer`).

```bash
cd lab && bash make_session.sh                     # produit ~/examen-etudiants à la fin (5/5)
cd ~/projet_secu && bash clean-pour-etudiants.sh --dry-run   # montre ce qui part, sans rien toucher
bash clean-pour-etudiants.sh                       # copier seul : ../examen-etudiants
bash clean-pour-etudiants.sh --out /chemin --remplacer       # autre destination, relances acceptées
cd ~/projet_secu && bash clean-pour-etudiants.sh --sur-place  # JOUR J : supprime ici (avec archive)
```

Le **mode par défaut (copie sans `.git`) est celui qu'on distribue** : supprimer un fichier d'un dépôt git ne
le supprime pas de l'historique (`git show HEAD~1:solution/corrige.md` le ressort en une seconde).
`--remplacer` n'écrase que ce que le script a produit lui-même (fichier marqueur `.copie-etudiants`) ou un
dossier vide : il refuse d'effacer un arbre qu'il n'a pas créé. `--sur-place` (ou `make_session.sh --vm-propre`)
archive d'abord tout ce qu'il efface dans `../prof-sauvegarde-<date>.tar.gz`, mais rend ce poste incapable de
préparer une session (il perd `make_session.sh`) : donc **après** la préparation, jamais avant. La fiche de
session est déplacée dans `~/examen-fiches/` par `--vm-propre` — et sortez-la de la VM, un compte sudo la lit.
`--retirer-init-sql` enlève aussi le fichier qui contient le secret de B2 — dans ce cas ne plus jamais recréer
les volumes (`docker compose down -v`) sur ce poste, la base serait vide.

Le script **s'efface lui-même** en fin de course (en copie : absent de la copie ; en `--sur-place` : archivé
puis supprimé) — ses motifs de contrôle énumèrent les mots de passe du labo.

Ce qui reste lisible est assumé (§6 de `01-environnement.md`) : les mots de passe du `docker-compose.yml`, et
surtout `sudo` + `docker` sur le compte `kali`. La notation ne repose donc pas sur le secret des fichiers,
mais sur la chaîne de preuve exigée par le barème et sur l'entretien.

## Checklist avant le blanc (semaine de révision)

- [ ] `bash lab/prep-vm.sh` sur une Kali neuve → snapshot « examen-base » → les 4 parties sont faisables sans Internet (VM sans adaptateur sortant)
- [ ] Chronométrer chaque partie en faisant soi-même le sujet (cible : finir avec 10 min de marge)
- [ ] Vérifier que chaque question a une réponse **vérifiable en 30 s** dans le corrigé
- [ ] Tester le blocage pare-feu : VM adaptateur sortant coupé → `bash lab/make_session.sh --locked` refuse la fiche si elle sort encore ; vérifier aussi `searchsploit` hors ligne
- [ ] Générer une **variante** : `bash lab/make_variante.sh --seed N` (site ACME + fiche des nouvelles réponses) pour que deux groupes ne planchent pas sur des données identiques
- [ ] Après la variante : le script affiche déjà « CORRIGÉ CONFORME » ; sinon `bash lab/check-corrige.sh --seed N` et corriger (ou `--reset`)
- [ ] **Déplacer les fiches hors de la VM** (`fiche-session-*.txt`, `fiche-variance-*.txt`, en mode 600) : ce sont les correctifs de la session, elles ne doivent pas rester dans `lab/` sous les yeux des étudiants — ou lancer `make_session.sh --vm-propre`, qui déplace la fiche dans `~/examen-fiches/` et nettoie le poste
- [ ] Vérifier la **copie étudiante** produite en 5/5 (`~/examen-etudiants`) : le script y valide déjà `docker compose config` avec une clé factice — les étudiants ne démarrent pas compose eux-mêmes (l'environnement vient de `make_session.sh`), donc la garde `${EXAM_CTF_KEY}` ne les gêne jamais. Le dépôt prof, avec son historique git, reste chez vous
- [ ] `git clone` du dépôt dans la VM Kali **avant** le confinement réseau (§4 de `01-environnement.md`)

## Préparation de l'entretien (10-15 min)

Questions probables du prof, à savoir défendre :
1. **Pourquoi des PCAP plutôt que des attaques live en partie C ?** → sécurité (jamais d'attaque réelle
   même en labo pendant un examen), stabilité (pas de dépendance aux images SEED/au réseau), et
   l'examen teste la compréhension, pas la frappe ; le TP3 avait déjà posé ce cadre (« côté défense »).
2. **Pourquoi aucun site autorisé au pare-feu ?** → tout est local par construction ; la moindre
   autorisation (moteur de recherche, dictionnaire en ligne) recrée une inégalité d'accès et un risque
   de fuite. Les seules ressources légitimes (images, `searchsploit -u`, apt) sont préparées **avant** le confinement.
3. **Pourquoi TP6 hors examen ?** → son image + Metasploit pèsent lourd, une chaîne complète d'exploitation
   ne se valide pas en 2 h avec 4 autres parties ; ses concepts (pivot, SUID) sont déjà interrogés en QCM/synthèse.
4. **Qu'est-ce qui empêche le recyclage des fiches de TP ?** → trois couches indépendantes : les codes
   CTF de la partie D sont des `HMAC_SHA1(clé_de_session, nom)` recalculés à chaque examen ; les PCAP
   sont régénérés par seed (IP/MAC/identifiants volés différents) ; la copie du site ACME est éditée
   avant session. Et toutes les questions exigent une preuve produite **pendant** l'examen.

## Ressources extérieures utilisées (et pourquoi)

| Ressource | Usage dans l'examen |
|---|---|
| [Pwning OWASP Juice Shop — chapitre CTF](https://pwning.owasp-juice.shop/companion-guide/latest/part4/ctf.html) + code source `lib/utils.ts` (v20.3.0) | Mode CTF de la partie D : codes de défi = `HMAC_SHA1(CTF_KEY, nom)` → anti-recyclage par rotation de clé ; le mode masque aussi indices et lien GitHub (anti-solution en ligne). Vérifié dans le code source, pas seulement dans la doc. |
| [juice-shop-ctf-cli](https://github.com/juice-shop/juice-shop-ctf) | Option conservée si on veut un jour un vrai score board CTFd ; non requis ici (l'examen n'a qu'une poignée de défis, le code noté suffit). |
| [Wireshark SampleCaptures](https://wiki.wireshark.org/SampleCaptures) et la liste de PCAP publics de [NetreSec](https://www.netresec.com/?page=PcapFiles) | Banque d'exemples de référence pour calibrer la difficulté des captures de la partie C ; nos PCAP à nous restent générés par script (réponses reproductibles par seed). |
| Framework [CCA — Cybersecurity Curriculum Assessment](https://dl.acm.org/doi/10.1145/3430857) (Sherman et al., best paper CSE 2021) | Méthodologie des QCM : scénario + racine + distracteurs fondés sur les conceptions erronées connues (cf. `03-bareme.md`). |
| [Hackazon](https://github.com/appsecco/hackazon) (app e-commerce vulnérable alternative) | Piste écartée pour le cœur de l'examen (pas de codes de défi vérifiables, maintenance incertaine), mais documentée comme variante possible si on veut tester le **transfert** sur une application que les étudiants n'ont jamais vue. |
