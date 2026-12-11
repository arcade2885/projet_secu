# TP5 — Texte de remise Moodle (brouillon à personnaliser)

**Rendu exigé :** pour une mission, la capture du **moment clé** (valeur/requête modifiée) + le
résultat + une phrase mécanisme + défense. Scoreboard = plus. Pas de flag dans l'explication.

## Option recommandée — M1 IDOR sur le panier (`bid`)

- **Captures :** `Capture d'écran 2026-11-25 142300.png` (DevTools → Session Storage, `bid = 4`,
  la valeur que je change) + ⬜ ajouter la capture du **flag code** de ce défi si tu ne l'as pas.
- **Commande / outil :** DevTools (Application → Local/Session Storage), modification de `bid`,
  rechargement de la page panier.

Phrase (à réécrire avec TES mots) :

> En changeant simplement le `bid` dans le Session Storage, j'affiche le panier d'un autre client :
> l'application se fie à un identifiant venu du navigateur sans vérifier qu'il m'appartient — c'est
> une référence directe non contrôlée (IDOR). Défense : le serveur doit contrôler **à chaque
> requête** que l'objet demandé appartient bien à l'utilisateur authentifié (deny by default) ; un
> ID côté client ne prouve rien et changer son encodage n'y change rien.

## Alternative — M3 logique métier (« Payback Time », quantité négative)

- **Captures :** `151050.png` (panier : quantité **-100**, total **-199₨**) + `152931.png`
  (défi résolu). Optionnel : `151220.png` (l'API accepte `"quantity": -100`).
- Phrase possible : l'API accepte une quantité négative sans la valider → le total devient négatif
  et « rembourser » un panier solde le défi. Défense : **validation serveur des invariants métier**
  (quantité ≥ 1, montant recalculé côté serveur, jamais fait confiance au client).

## Alternative — HPP (`BasketId` dupliqué)

- **Capture :** `153551.png` seule montre la requête trafiquée ET le résultat : `POST /api/BasketItems`
  avec deux `BasketId` (7 puis 5) → produit déposé dans le panier d'un autre.
- Phrase possible : l'application lit une version ambiguë du paramètre dupliqué (chaque composant
  de la chaîne ne garde pas la même valeur) — « parameter pollution ». Défense : rejeter les
  paramètres en double au parsing, et valider que le panier modifié est bien celui de l'appelant.
