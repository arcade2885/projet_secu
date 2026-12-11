# Exercice 1 — ARP cache poisoning & MITM

*(À compléter en séance, puis renommer `README.md` dans le ZIP. Captures attendues :
`arp -n` avant/après + Wireshark avec identifiants Telnet.)*

## Ce que j'ai fait

- **Task 1 — variante A (request)** : empoisonnement du cache ARP de la victime `______`
  depuis l'attaquant `______` (MAC attaquant relevée via `ip addr` : `____________`).
  Commandes / outil utilisé : ______________________________________
- **Variantes B (reply) et C (gratuitous ARP)** : essayées. Observations :
  ______________________________________________________________________
- **Task 2 — MITM sur Telnet** : l'attaquant se place entre la victime et le serveur,
  session Telnet interceptée, Wireshark ouvert sur l'interface du labo.

## Ce que j'ai observé

| Contrôle | Résultat | Capture |
|---|---|---|
| `arp -n` sur la victime **avant** | MAC passerelle = `____________` | `ex1-arp-avant.png` |
| `arp -n` sur la victime **après** | MAC de la passerelle remplacée par celle de l'attaquant `____________` | `ex1-arp-apres.png` |
| Wireshark (filtre `telnet`) | identifiant lu : `______` — mot de passe lu en clair : `______` | `ex1-wireshark.png` |

## Ce que j'ai compris

- Pourquoi l'attaque marche : ARP ne vérifie rien, la victime croit toute réponse non sollicitée.
  ______________________________________________________________________
- Les trois variantes de la Task 1 ont-elles toutes marché ? Laquelle est la plus discrète /
  la plus efficace selon mes observations ? ____________________________________________
- Qu'aurait-il pu empêcher la lecture du mot de passe en Task 2 ? (chiffrer : SSH/HTTPS ;
  segments : ports sécurisés/DNA ; détection : alertes ARP) ______________________________
