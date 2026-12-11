# TP2 — Reconnaissance active · Notes de remise

## Ce qu'il faut rendre

1. **`tp2/fiche.md`** dans le dépôt Git perso (modèle : `fiche-modele.md` du TP) :
   - **carte des 7 cibles** : IP, ports/protocoles, service/version ou « non identifié » ;
   - **deux constats expliqués** : preuve, condition d'accès, risque, recommandation ;
   - une conclusion : quoi corriger en premier et comment vérifier sans casser les usages utiles.
2. Les **outputs de scan** et le **PCAP** (dossier `~/tp2-traces` sur Kali → à copier dans le dépôt).
3. **Pour Moodle** : une capture d'un résultat marquant + la commande + une phrase d'explication,
   avec **le matricule visible dans la preuve** (`echo "TP2 - VOTRE_MATRICULE"` avant de rejouer la commande).
4. *(Bonus)* **Deux challenges Root-Me réseau**, à rendre sur Moodle **avant le TP3** :
   pseudo Root-Me + pour chaque challenge un constat (preuve, condition, risque, recommandation)
   en 5-10 lignes, **sans le flag**.

## Captures disponibles ici

| Fichier | Contenu | Usage |
|---|---|---|
| `Capture d'écran 2026-10-21 091900.png` | `sudo nmap -sn 172.21.0.0/24` — DMZ : .10, .11, .13, .14 up (+ passerelle .1) | Mission 1a — host discovery DMZ |
| `Capture d'écran 2026-10-21 091933.png` | `sudo nmap -sn 172.22.0.0/24` — LAN : .12, .13, .14 up (+ passerelle .1) | Mission 1a — host discovery LAN |

## Fichiers de traces récupérés (dossier `traces/` d'ici)

- `traces/scan-dmz.txt`, `traces/scan-lan.txt`, `traces/scan-redis.txt` → outputs `nmap -sV` de la
  mission 1b. À joindre tels quels à la fiche (avec le PCAP manquant).

## Reste à faire

- [x] **Brouillon de fiche prêt** : [`fiche-brouillon.md`](fiche-brouillon.md) — carte des 7 cibles
      remplie depuis tes vrais scans + 2 constats pré-rédigés (Redis sans auth ; secret de backup
      SMB↔MySQL). Les lignes ⬜ = commandes à relancer pour avoir la preuve, puis recopier ta sortie.
- [ ] **Re-capturer une preuve avec le matricule visible** (obligation Moodle) — les captures actuelles n'en portent pas
- [ ] PCAP `reseau.pcapng` de la mission 2d (tshark sur le bridge interne + community SNMP lisible) — absent
- [ ] Conclusion mission 3 : bannière Apache 2.4.49 → CVE-2021-41773 → preuve path traversal → correction (3 lignes)
- [ ] Rédiger `tp2/fiche.md` (carte complète des 7 cibles + 2 constats argumentés) → base : `fiche-brouillon.md`
- [ ] *(Bonus)* 2 challenges Root-Me rendus avant le TP3

👉 Preuve matriculée, PCAP et sorties des constats à produire chez toi : voir
[`../REPRENDRE-CAPTURES.md`](../REPRENDRE-CAPTURES.md) (section TP2, ~30 min).
