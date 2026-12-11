# Examen — Sécurité des réseaux          *(nom, prénom, matricule)*

**Durée : 2 h · Individuel · Sans aucun accès Internet** (le pare-feu est vérifié : `curl https://example.com` doit échouer)
**Périmètre autorisé :** les réseaux du labo `172.21.0.0/24`, `172.22.0.0/24`, `127.0.0.1:8080` et `127.0.0.1:3000`.
Tout le reste est interdit et bloqué. **Documents autorisés :** l'aide-mémoire « commandes à connaître »
(`~/examen/04-aide-memoire-commandes.md`, aussi distribué sur papier) — de la syntaxe seule, aucune réponse du
labo dedans. Aucun autre document, aucun cours, aucun téléphone.

**Rendu :** dans ton dossier `~/examen-rendu/` — la **feuille de réponses** (ce fichier complété) + les
**captures d'écran** nommées comme indiqué (`A1.png`, `B2-constat1.png`, …). Le dossier est copié sur le
share de collecte en fin de séance. Une réponse sans preuve (capture ou sortie recopiée) ne vaut pas.

| Partie | Temps conseillé | Points |
|---|---|---|
| A — Exposition OSINT d'ACME | 20 min | /3 |
| B — Surface d'attaque du réseau interne | 30 min | /4 |
| C — Analyse des captures de l'incident | 25 min | /4 |
| D — Audit du site e-commerce | 30 min | /4 |
| QCM + synthèse finale | 15 min | /5 |

> Déjà en marche au début de l'examen : le site ACME (`http://localhost:8080`), les cibles internes,
> Juice Shop (`http://localhost:3000`). Les captures de l'incident sont dans `~/examen/captures/`.

---

## Contexte

ACME-BE (Louvain-la-Neuve) t'embauche comme junior en sécurité. La semaine a été mauvaise :
la direction découvre que son site public en dit trop, le réseau interne n'a jamais été audité,
trois captures réseau ont été relevées sur le switch pendant un incident survenu mardi, et le
nouveau site e-commerce doit être testé **avant** son ouverture. À toi de produire le travail demandé.

## Partie A — Exposition OSINT (/3)

Analyse la copie locale du site (`http://localhost:8080`) comme le ferait un fraudeur — uniquement
en lecture, aucun scan, aucune écriture.

**A1 (/2)** — Remplis dans la feuille de réponses **5 trouvailles** au format
`information | source (page/fichier) | méthode (outil/commande) | fuite volontaire ou non`.
Contraintes : au moins une trouvaille issue des **métadonnées d'un fichier**, et au moins une
visible **sans être destinée à l'être**.

**A2 (/1)** — Complète le « profil de la cible » du fraudeur au virement, **chaque ligne sourcée** :
qui convaincre · au nom de qui écrire (avec l'adresse e-mail **déduite**, pas publiée) · quand frapper.

📸 Captures `A1-*.png` : au moins une montrant la méthode d'une trouvaille non évidente.

## Partie B — Surface d'attaque du réseau interne (/4)

Les deux segments internes sont `172.21.0.0/24` (DMZ) et `172.22.0.0/24` (LAN). Les `.1` sont des
interfaces de la VM, pas des serveurs. **Aucun identifiant n'est fourni** : ce qu'il faut pour lire un
service fait partie de ce que tu dois trouver (tout est accessible en lecture dans le périmètre).

**B1 (/1)** — Carte complète des **sept cibles** : IP · ports/protocoles · service/version ou
« non identifié ». Puis répond en 2-3 lignes : pourquoi Redis (`172.21.0.13`) n'apparaît-il pas dans
un scan TCP par défaut, et pourquoi `172.22.0.14` reste-t-elle muette au même scan ?

**B2 (/3)** — **Deux constats argumentés**, chacun au format du cours :
`preuve (commande + sortie) · condition d'accès (invité / compte fourni / secret partagé) · risque réel
· ce que la preuve ne démontre PAS · protection + comment vérifier sans casser l'usage légitime`.
Contraintes : un constat basé sur un accès **sans aucun identifiant**, l'autre sur un **secret découvert**
dans une source accessible.

📸 Captures `B1-carte.png`, `B2-constat1.png`, `B2-constat2.png`.

## Partie C — L'incident vu par le défenseur (/4)

Mardi, trois captures ont été relevées sur le switch (`~/examen/captures/`). Ouvre-les avec
Wireshark ou tshark. Pour **chacune** : identifie l'attaque, cite **deux preuves techniques lisibles
dans la capture** (champs et valeurs), propose **une parade**.

**C1 — `capture-arp-telnet.pcap` (/1,5)** — Identifie + preuves + parade. De plus : donne les
identifiants volés dans cette session, et dis quel protocole aurait évité le vol.

**C2 — `capture-dns.pcap` (/1,25)** — Identifie + preuves (fais attention aux champs *answer*, *TTL*
et à la section *authority*) + parade. Combien de temps les victimes restent-elles trompées, et pourquoi ?

**C3 — `capture-synflood.pcap` (/1,25)** — Identifie + preuves (compte ce qui cloche dans le trafic
vers le port 80) + parade **au niveau du serveur**. Quel pilier de la triade CIA est atteint ici ?

📸 Une capture par question montrant les champs que tu cites (`C1-*.png`, …).

## Partie D — Audit du site e-commerce (/4)

`http://localhost:3000` (Juice Shop, même application qu'aux TPs 4 et 5). Burp est installé — attention :
son écoute par défaut (`127.0.0.1:8080`) est **déjà occupée par le site ACME**, ajoute un listener sur
`127.0.0.1:8090` et pointe le navigateur dessus (cf. aide-mémoire). Ce réglage n'est pas noté.
Pour chaque défi : **le code affiché à l'écran quand le défi est résolu** en preuve +
**une phrase mécanisme + une phrase défense**.

**D1 (/2)** — Contournement de l'authentification : connecte-toi sur le compte `admin@juice-sh.op`
sans son mot de passe. Explique ce que ta saisie est devenue dans la requête SQL, et la défense structurelle.

**D2 (/2)** — Au choix : **soit** déposer un produit dans le panier d'un autre client (référence côté
client non contrôlée), **soit** obtenir un total négatif en modifiant une quantité. Code de défi + phrase.

📸 Captures `D1-*.png`, `D2-*.png` montrant requête trafiquée ET résultat.

## QCM (/4) — une réponse par question, pas de justification

1. Lequel ne touche **jamais** les systèmes de la cible ? a) `nmap -sn` · b) lire un whois public · c) `smbclient -L`
2. Le base64 est… a) un chiffrement réversible avec clé · b) un encodage réversible sans clé · c) une fonction de hachage
3. L'ARP spoofing est possible car ARP… a) n'authentifie aucune réponse, elle est crue par défaut · b) chiffre mal ses requêtes · c) dépend du DNS
4. Un SYN flood épuise… a) la bande passante uniquement · b) la file de demi-connexions du serveur (disponibilité) · c) le cache ARP des clients
5. La parade structurelle contre les injections SQL est… a) filtrer les apostrophes · b) la requête paramétrée · c) cacher les messages d'erreur
6. Contre un IDOR, le serveur doit… a) encodifier les identifiants (base64) · b) vérifier à chaque requête que l'objet appartient à l'appelant · c) désactiver JavaScript
7. Un binaire avec le bit **SUID** s'exécute… a) avec les droits du propriétaire (souvent root) · b) uniquement en tant que root · c) avec les droits de l'utilisateur, sans exception
8. Après un empoisonnement de cache DNS, la supercherie disparaît quand… a) le serveur redémarre obligatoirement · b) le TTL des enregistrements injectés expire · c) jamais

## Synthèse (/1) — 3 lignes maximum

En te basant sur **tes** constats A→D : que doit corriger ACME **en premier**, et pourquoi ?
Comment vérifier la correction sans casser les usages légitimes ?

---

### Feuille de réponses (à compléter dans ce fichier)

**A1 — trouvailles**

| Information | Source | Méthode | Fuite volontaire ? |
|---|---|---|---|
|  |  |  |  |
|  |  |  |  |
|  |  |  |  |
|  |  |  |  |
|  |  |  |  |

**A2 — profil de la cible :** qui convaincre : … · au nom de qui / adresse déduite : … · quand : …

**B1 — carte des cibles**

| IP | Ports/protocoles | Service/version ou « non identifié » |
|---|---|---|
|  |  |  |

Redis invisible au scan par défaut parce que… ; `172.22.0.14` muette en TCP parce que… : …

**B2 — constat 1 / constat 2** (preuve · condition d'accès · risque · ce que la preuve ne démontre pas · protection + vérification) : …

**C1 :** attaque = … · preuves = … , … · identifiants volés = … · protocole qui aurait protégé = … · parade = …
**C2 :** attaque = … · preuves = … , … · durée de la supercherie et pourquoi = … · parade = …
**C3 :** attaque = … · preuves = … , … · pilier CIA = … · parade serveur = …

**D1 :** code de défi = `______` · mécanisme = … · défense = …
**D2 (choix : IDOR / quantité) :** code de défi = `______` · mécanisme = … · défense = …

**QCM :** 1_ 2_ 3_ 4_ 5_ 6_ 7_ 8_

**Synthèse :** …
