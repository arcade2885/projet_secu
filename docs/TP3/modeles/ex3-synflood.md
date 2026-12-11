# Exercice 3 — Rendre un service indisponible (SYN flood)

*(À compléter en séance, puis renommer `README.md` dans le ZIP. Captures attendues :
le nombre de `SYN_RECV` pendant le flood + la connexion légitime qui échoue.)*

Victime : `____________` port `______` — Attaquant : `____________`

## Ce que j'ai fait

- **Task 1.1** : SYN flood lancé avec le script Python fourni (`synflood.py`) depuis l'attaquant
  vers la victime, en utilisant une adresse source **usurpée** (IP aléatoire à chaque paquet).
- **Task 1.3 — SYN cookies** (vue ensemble) : protection activée sur la victime puis re-test.

## Ce que j'ai observé

| Contrôle | Résultat attendu | Capture |
|---|---|---|
| `netstat -tn` sur la victime **pendant** le flood | nombreuses connexions à l'état **`SYN_RECV`** (nombre relevé : `______`) | `ex3-synrecv.png` |
| Connexion légitime depuis l'utilisateur (`telnet`/`curl` vers le port) | **échoue pendant** le flood, **réussit après** l'arrêt | `ex3-legitime-echec.png` + `ex3-apres.png` |
| Après activation des SYN cookies (Task 1.3) | le service reste joignable malgré le flood | *(optionnel)* |

## Ce que j'ai compris

- Pourquoi le serveur est vulnérable **dès le SYN** : il réserve un slot de connexion demi-ouverte
  avant toute vérification ; l'attaquant inonde ces demi-connexions et épuise la file → **Impact**
  (disponibilité, pilier CIA menacé). _________________________________________________
- Pourquoi le labo **désactive exprès une protection** sur la victime : ___________________
- Comment les **SYN cookies** protègent : encoder l'état dans le numéro de séquence au lieu de
  stocker la demi-connexion → pas de mémoire épuisable. _________________________________
