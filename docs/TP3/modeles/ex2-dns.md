# Exercice 2 — DNS cache poisoning (serveur DNS local)

*(À compléter en séance, puis renommer `README.md` dans le ZIP. Captures attendues :
le `dig` empoisonné + les fausses entrées dans le cache du serveur.)*

Nom visé choisi (rester sur celui-là tout l'exercice) : **www.example.___**
Adresse de l'attaquant : `____________` — Serveur DNS local : `____________`

## Ce que j'ai fait

- **Task 2** : empoisonnement du cache du serveur DNS local avec le script fourni
  (`dns_sniff_spoof.py`) pendant qu'une requête légitime est lancée depuis la machine utilisateur.
- Le script ajoute aussi les mécanismes des **Tasks 3 et 5** (faux enregistrement **NS**,
  section **additionnelle**) — ce qu'il ajoute : ______________________________________

## Ce que j'ai observé

| Contrôle | Résultat attendu | Capture |
|---|---|---|
| `dig www.example.___` depuis la machine utilisateur | renvoie l'adresse de l'**attaquant** `____________` au lieu de la vraie | `ex2-dig.png` |
| Cache du serveur DNS local (requête de contrôle) | contient les **fausses entrées** (A + NS + section additionnelle) | `ex2-cache.png` |

## Ce que j'ai compris

- Combien de temps la victime reste trompée : lié au **TTL** des enregistrements injectés
  (`______`) — après expiration, le cache repasse à l'heure. ____________________________
- Pour quels noms est-on trompé ? Avec un faux **NS**, c'est toute la **zone** qui est détournée,
  pas seulement le nom testé. _________________________________________________________
- Pourquoi la section additionnelle rend l'attaque plus efficace : _______________________
