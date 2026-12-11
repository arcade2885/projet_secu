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
| **B — Surface d'attaque** | TP2 | Scanne les segments `172.21/22`, complète une carte, rédige 2 constats au format preuve/condition/risque/recommandation | 28 min | 4 |
| **C — L'incident vu par le défenseur** | TP3 | Analyse 3 PCAP (ARP poisoning + Telnet volé · DNS spoofé · SYN flood) : identifier, prouver, défendre | 23 min | 4 |
| **D — Audit du site e-commerce** | TP4+TP5 | Juice Shop local : SQLi login + IDOR ou quantité négative → codes de défi comme preuve + phrases mécanisme/défense | 27 min | 4 |
| **QCM + synthèse** | toutes | 6 QCM théoriques + priorisation « quoi corriger en premier » | 12 min | 5 (QCM 3 + synthèse 2) |

**Total : /20.** Les temps conseillés font 110 min sur 120 : 10 min de réserve pour les transitions.
TP6 est volontairement exclu (justification dans `03-bareme.md`).

## Contenu du dossier

```
project_examen/
├── README.md                  ← ce fichier
├── 01-environnement.md        ← IMAGES VM + PROGRAMMES + PARE-FEU (la partie exigée en tête de rendu)
├── 02-sujet.md                ← le sujet distribué aux étudiants (autonome, prêt à imprimer)
├── 03-bareme.md               ← barème, grille, mapping séances ↔ objectifs ↔ missions
├── 04-aide-memoire-commandes.md ← commandes à connaître (remis pendant l'examen ; aucune valeur du labo)
├── clean-pour-etudiants.sh    ← nettoie CE clone pour les étudiants (corrige, barème, scripts prof, .git)
├── lab/
│   ├── docker-compose.yml     ← environnement d'examen complet et autonome (cibles TP embarquées)
│   ├── cibles/                ← copies conformes des cibles validées en TP1/TP2 (site, web, ssh, smb, db, snmp)
│   ├── prep-vm.sh             ← prépare la VM Kali UNE fois avant le snapshot « examen-base »
│   ├── make_session.sh        ← prépare UNE session : clé+seed+PCAP+up+audit+fiche+nettoyage (réflexe du jour J)
│   ├── check-examen.sh        ← vérifie l'environnement complet (conteneurs, cibles, CTF, PCAP) → exit 0 = prêt
│   ├── check-corrige.sh       ← rejoue les questions A→D et vérifie que le corrigé est conforme au vivant
│   ├── make_pcaps.py          ← génère les 3 PCAP de la partie C (seed = réponses reproductibles)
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
                                    # + nettoyage du dépôt pour les étudiants (5/5)
cd lab && bash make_session.sh --locked   # idem + exige l'étanchéité (VM sans sortie Internet)
cd lab && bash make_session.sh --sans-clean   # prépare SANS nettoyer (tests, ou préparation d'un autre groupe)
```

`make_session.sh` déroule 5 étapes : (1) PCAP régénérés avec le seed de la session + placement des
fichiers étudiants (`~/examen/captures`, aide-mémoire, `~/examen-rendu`) ; (2) `docker compose up -d`
+ attente MySQL/Samba (~90 s) ; (3) audit `check-examen.sh` ; (4) fiche session (codes CTF + réponses
PCAP) ; (5) nettoyage du clone pour les étudiants.

`--locked` est le réflexe du jour J : la fiche n'est pas produite si la VM sort encore sur Internet.
Le nettoyage (5/5) ne se déclenche **qu'après un audit vert** : `check-examen.sh` en échec fait sortir
le script avant la fiche et avant le nettoyage. Pendant les essais on garde `--sans-clean`.

### Anti-recyclage : deux axes automatiques + une option manuelle

- **Clé CTF de session** (`EXAM_CTF_KEY`) : les codes de défi de la partie D sont des
  `HMAC_SHA1(clé, nom)` recalculés à chaque examen.
- **Seed des PCAP** (`make_pcaps.py --seed N`) : IP/MAC/identifiants volés différents à chaque session.
- **Variante manuelle du site ACME (optionnelle)** : éditer `cibles/site/` avant la session (dates du
  salon, nom du comptable, jetons `ACME{…}`), puis `docker compose restart acme-site`. Les questions
  sont génériques, seule la réponse change ; `check-corrige.sh` vérifie le profil A2 par rôle et reste
  vert quelle que soit l'édition.

### Vérifier que les réponses attendues sont justes (`check-corrige.sh`)

`check-examen.sh` prouve que l'environnement **tourne** ; `check-corrige.sh` va plus loin : il rejoue
les questions A→D et vérifie que chaque réponse du corrigé est bien **découvrable** dans l'instance
vivante (jetons OSINT, versions des bannières, secret MySQL en clair, preuves des trois PCAP, SQLi
admin de Juice Shop). À lancer après toute retouche des cibles :

```bash
cd lab && bash check-corrige.sh --seed 30483    # seed = celui de la fiche session en cours
```

Sortie : « CORRIGÉ CONFORME » et code 0, sinon liste des divergences `[!!]`. Le test de la partie D
est **non destructif** par défaut (il confirme le point d'injection sans authentifier l'admin) ;
`--d1-live` fait le test complet, puis reconstruire Juice Shop avant de distribuer le sujet.

### Nettoyer le clone pour les étudiants (`clean-pour-etudiants.sh`)

Les étudiants travaillent **dans ce dossier** — celui reçu par `git clone`. Le nettoyage emporte les
documents prof (README, 01-environnement, 03-bareme, corrigé), les scripts de préparation et d'audit,
les générateurs de réponses, les fiches de session, **et le dossier `.git`** (dans un clone, supprimer
un fichier ne le supprime pas de l'historique). Tout ce qui part est archivé **avant** la suppression
dans `~/prof-sauvegarde-<date>.tar.gz` — c'est le seul moyen de remettre les outils prof sur un poste
nettoyé : `tar xzf ~/prof-sauvegarde-*.tar.gz -C ~/projet_secu`. Le script s'efface lui-même en fin de
course et vérifie son propre travail (aucun fichier prof résiduel, aucune valeur du corrigé dans le
sujet ni l'aide-mémoire).

Ce qui reste lisible est assumé (§6 de `01-environnement.md`) : les mots de passe du
`docker-compose.yml`, et surtout `sudo` + `docker` sur le compte `kali`. La notation ne repose donc pas
sur le secret des fichiers, mais sur la chaîne de preuve exigée par le barème et sur l'entretien.

## Checklist avant le blanc (semaine de révision)

- [ ] `bash lab/prep-vm.sh` sur une Kali neuve → snapshot « examen-base » → les 4 parties sont faisables sans Internet (VM sans adaptateur sortant)
- [ ] Chronométrer chaque partie en faisant soi-même le sujet (cible : finir avec 10 min de marge)
- [ ] Vérifier que chaque question a une réponse **vérifiable en 30 s** dans le corrigé
- [ ] Tester le blocage pare-feu : VM adaptateur sortant coupé → `bash lab/make_session.sh --locked` refuse la fiche si elle sort encore
- [ ] Générer une **variante** (optionnelle) : éditer `cibles/site/` à la main, puis `bash lab/check-corrige.sh --seed N`
- [ ] **Récupérer les fiches hors du dépôt** : `make_session.sh` déplace la fiche dans `~/examen-fiches/` en 5/5 — imprimez-les ou sortez-les sur support amovible (elles contiennent les correctifs, et un compte sudo les lit)
- [ ] Vérifier le **dépôt nettoyé** tel que les étudiants le verront : plus de `solution/`, plus de `.git`, sujet + `lab/` intacts
- [ ] Tester le **retour en arrière** pour un second groupe : `tar xzf ~/prof-sauvegarde-*.tar.gz -C ~/projet_secu` (ou restauration de l'instantané + re-clone)
- [ ] `git clone` du dépôt dans la VM Kali **avant** le confinement réseau (§4 de `01-environnement.md`)

## Préparation de l'entretien (10-15 min)

Questions probables du prof, à savoir défendre :
1. **Pourquoi des PCAP plutôt que des attaques live en partie C ?** → sécurité (jamais d'attaque réelle
   même en labo pendant un examen), stabilité (pas de dépendance aux images SEED/au réseau), et
   l'examen teste la compréhension, pas la frappe ; le TP3 avait déjà posé ce cadre (« côté défense »).
2. **Pourquoi aucun site autorisé au pare-feu ?** → tout est local par construction ; la moindre
   autorisation (moteur de recherche, dictionnaire en ligne) recrée une inégalité d'accès et un risque
   de fuite. Les seules ressources légitimes (images, `searchsploit -u`, apt) sont préparées **avant**
   le confinement.
3. **Pourquoi TP6 hors examen ?** → son image + Metasploit pèsent lourd, une chaîne complète
   d'exploitation ne se valide pas en 2 h avec 4 autres parties ; ses concepts (pivot, SUID) sont déjà
   interrogés en QCM/synthèse.
4. **Qu'est-ce qui empêche le recyclage des fiches de TP ?** → deux couches automatiques indépendantes :
   les codes CTF de la partie D sont des `HMAC_SHA1(clé_de_session, nom)` recalculés à chaque examen ;
   les PCAP sont régénérés par seed (IP/MAC/identifiants volés différents). En option, la copie du site
   ACME peut être éditée à la main avant session. Et toutes les questions exigent une preuve produite
   **pendant** l'examen.

## Ressources extérieures utilisées (et pourquoi)

| Ressource | Usage dans l'examen |
|---|---|
| [Pwning OWASP Juice Shop — chapitre CTF](https://pwning.owasp-juice.shop/companion-guide/latest/part4/ctf.html) + code source `lib/utils.ts` (v20.3.0) | Mode CTF de la partie D : codes de défi = `HMAC_SHA1(CTF_KEY, nom)` → anti-recyclage par rotation de clé. Vérifié dans le code source, pas seulement dans la doc. |
| [Wireshark SampleCaptures](https://wiki.wireshark.org/SampleCaptures) + PCAP publics de [NetreSec](https://www.netresec.com/?page=PcapFiles) | Banque d'exemples pour calibrer la difficulté des captures de la partie C ; nos PCAP restent générés par script (réponses reproductibles par seed). |
| Framework [CCA — Cybersecurity Curriculum Assessment](https://dl.acm.org/doi/10.1145/3430857) (Sherman et al., best paper CSE 2021) | Méthodologie des QCM : scénario + racine + distracteurs fondés sur les conceptions erronées connues (cf. `03-bareme.md`). |
| [Hackazon](https://github.com/appsecco/hackazon) (app e-commerce vulnérable alternative) | Piste écartée pour le cœur de l'examen (pas de codes de défi vérifiables), documentée comme variante possible. |
