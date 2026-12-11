# TP4 — Texte de remise Moodle (brouillon à personnaliser)

**Rendu exigé :** une capture d'une requête Burp **modifiée** + son résultat + une phrase qui
explique le mécanisme et sa défense. Pas de flag.

## Option recommandée — SQLi sur le formulaire de login

- **Capture :** `Capture d'écran 2026-11-18 160823.png` (Burp : `POST /rest/user/login` avec
  `"email":"admin@juice-sh.op'--"` → réponse **200 + jeton JWT admin** — requête trafiquée ET
  résultat sur la même image).
- **Commande / outil :** interception dans Burp Suite (Proxy → Intercept / Repeater), envoi de la
  requête modifiée vers `http://localhost:3000/rest/user/login`.

Phrase (à réécrire avec TES mots — c'est l'explication qui est notée) :

> En injectant `'--` dans le champ e-mail, ma saisie ferme la chaîne de la condition SQL et
> commente la comparaison du mot de passe : la requête devient « vrai pour n'importe quel mot de
> passe » et l'API délivre un jeton administrateur. L'application est vulnérable car elle colle mes
> données dans le code de sa requête. Défense : **requêtes paramétrées** (la saisie ne peut plus
> changer la structure de la requête), compte SQL aux droits minimaux, et validation côté serveur.

## Alternative — UNION SELECT (données extraites)

- **Captures :** `155531.png` (requête `GET /rest/products/search?q=` avec l'UNION) + `155543.png`
  (réponse : e-mails et **hash MD5** des utilisateurs, dont `admin@juice-sh.op`).
- Phrase possible : l'injection UNION ajoute une deuxième requête SELECT à celle de l'application →
  ses colonnes s'affichent dans la réponse de recherche. Même défense (paramétrage) + moindres
  privilèges sur le compte SQL qui ne devrait pas pouvoir lire la table des utilisateurs via la
  fonction « recherche produits ».

## Bonus (si fait) — hash MD5 du compte admin

`hash-identifier` / dictionnaire (`john`, `hashcat -m 0`, ou site de rainbow tables pour un mot de
passe courant) → expliquer : MD5 sans sel = calcul hors-ligne massif et comparaisons pré-calculées ;
défense = **bcrypt/argon2 avec sel** (lents, uniques par utilisateur).
