# TP3 — Attaques réseau (ARP · DNS · TCP) · Notes de remise

## Ce qu'il faut rendre

Un **ZIP sur le devoir Moodle du TP3** contenant :
- un court **README par exercice** (ce que vous avez fait, observé, compris) ;
- les **captures d'écran des moments clés**.

Des modèles prêts à remplir sont dans [`modeles/`](modeles/) : `ex1-arp.md`, `ex2-dns.md`,
`ex3-synflood.md`. Complétez-les en séance et renommez-les `README.md` par dossier dans le ZIP.

## Captures exigées par exercice (à faire EN SÉANCE, au fil de l'eau)

| Exercice | Captures obligatoires |
|---|---|
| **Ex1 — ARP + MITM** | ① cache ARP de la victime **avant / après** l'empoisonnement (`arp -n`) ; ② capture Wireshark où l'on lit l'**identifiant et le mot de passe** Telnet en clair |
| **Ex2 — DNS local** | ① `dig` depuis la machine utilisateur qui renvoie l'**adresse de l'attaquant** ; ② les **fausses entrées dans le cache** du serveur DNS local |
| **Ex3 — SYN flood** | ① le **nombre de connexions `SYN_RECV`** pendant le flood (`netstat -tn` sur la victime) ; ② la **connexion légitime qui échoue** (puis réussit quand on arrête) |

## État du dossier

⚠️ **Exercices faits en séance mais aucune capture** — ce dossier est vide. Tout est à rejouer
à la maison pour produire les captures : procédures complètes dans
[`../REPRENDRE-CAPTURES.md`](../REPRENDRE-CAPTURES.md) (section TP3, ~2 h).

## Règles de la séance (rappel)

- Un seul labo à la fois (les trois partagent `10.9.0.0/24`) ; entre deux exercices :
  `docker compose down` du labo terminé, `up -d` du suivant.
- **Jamais de `down` en plein exercice** : les adresses MAC changent et l'attaque tombe.
- Un terminal par machine, ouvert toute la séance ; relevez IP/MAC vous-même (`ip addr`) et
  mettez-les en variables en tête des scripts.
- Avant de conclure « ça ne marche pas » : relancer la commande de contrôle (`arp -n`, `dig`,
  `netstat -tn`) — souvent un cache ou une adresse périmée.

## À faire / à sauter (rappel)

| Ex1 | Ex2 | Ex3 |
|---|---|---|
| Task 1 (variante A à fond, B et C essayées + notées), Task 2 (MITM Telnet + Wireshark ouvert). Sauter Task 3. | Task 2 (le script couvre aussi 3 et 5 — regarder ce qu'il ajoute). Sauter Tasks 1 et 4. | Task 1.1 (Python), Task 1.3 (SYN cookies, en fin de séance). Facultatif : Task 2. Sauter 1.2, 3, 4. |

## Bonus (maison)

Cap ou Pcap (Hackropole/ANSSI) — hors ZIP, à rendre séparément si demandé sur Moodle.
