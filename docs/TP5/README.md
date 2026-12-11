# TP5 — Sécurité web : contrôle d'accès · Notes de remise

## Ce qu'il faut rendre (Moodle)

Pour **une des missions** : une capture du **moment clé** (la requête modifiée ou la valeur
changée) + son **résultat** + une phrase qui explique le mécanisme et sa défense.
Les captures du **scoreboard** sont un plus. Une explication, pas un flag.

## Captures disponibles ici

| Fichier | Contenu | Mission |
|---|---|---|
| `Capture d'écran 2026-11-25 141937.png` | Page panier du Juice Shop (onglet CTFd ouvert) | contexte |
| `Capture d'écran 2026-11-25 142300.png` | DevTools → Session Storage : **`bid = 4`** (l'ID du panier, côté client) | M1 — IDOR |
| `Capture d'écran 2026-11-25 151050.png` | Panier avec quantité **-100**, total **-199₨** | M3 — logique métier |
| `Capture d'écran 2026-11-25 151220.png` | Réponse API `BasketItems` : `"quantity": -100` acceptée | M3 |
| `Capture d'écran 2026-11-25 152931.png` | Défi **« Payback Time »** résolu (+ flag code) | M3 — résultat |
| `Capture d'écran 2026-11-25 153531.png` | Défi **« Manipulate Basket »** (HPP) résolu (+ flag code) | Compétition HPP |
| `Capture d'écran 2026-11-25 153551.png` | Burp : `POST /api/BasketItems` avec **deux `BasketId`** (7 puis 5) → produit déposé dans le panier d'un autre | Compétition HPP |

**Candidates idéales :**
- M1 (IDOR) : `142300` (la valeur changée) — à associer au flag code affiché ;
- M3 (Payback Time) : la paire `151050` + `152931` (valeur truquée → défi résolu) ;
- HPP : `153551` seule montre requête trafiquée **et** résultat (`BasketId: 5`).

## Phrase d'explication — exemple à adapter pour la M1 (IDOR)

> En changeant le `bid` dans le Session Storage, j'accède au panier d'un autre car l'application
> se fie à un identifiant venu du client sans vérifier qu'il m'appartient. Défense : le serveur
> doit contrôler, **à chaque requête**, que l'objet demandé appartient à l'utilisateur connecté
> (deny by default) — un ID fourni par le navigateur ne prouve rien.

## Reste à faire

- [x] **Texte de remise prêt** : [`remise-moodle.md`](remise-moodle.md) (option IDOR `bid` recommandée,
      phrases rédigées pour les 3 missions couvertes par tes captures — à reformuler avec tes mots)
- [ ] Choisir la mission + rédiger la phrase (mécanisme + défense) dans mes mots
- [ ] Capture du **flag code** de la mission choisie si pas déjà là (M1 notamment)
- [ ] *(Plus)* Capture du scoreboard de classe / du score-board CTF
