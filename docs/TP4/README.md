# TP4 — Sécurité web : injection (SQLi, XSS) · Notes de remise

## Ce qu'il faut rendre (Moodle)

**Une capture d'une requête Burp modifiée + son résultat + une phrase qui explique le mécanisme
et sa défense.** On veut des données et une explication, **pas un flag**.
Les captures de la finale BeEF (binôme hooké, action réussie) = **bonus**.

## Captures disponibles ici

| Fichier | Contenu | Mission |
|---|---|---|
| `Capture d'écran 2026-11-18 155531.png` | Burp Repeater : `GET /rest/products/search?q=` avec **UNION SELECT** (email, password) — requête + réponse 200 | M2 — SQLi UNION |
| `Capture d'écran 2026-11-18 155543.png` | Suite de la réponse : ligne `admin@juice-sh.op` avec son **hash MD5** extrait par l'UNION | M2 (+ bonus hash) |
| `Capture d'écran 2026-11-18 160715.png` | Formulaire de login rempli : e-mail `admin@juice-sh.op' --` | M1 — SQLi login |
| `Capture d'écran 2026-11-18 160823.png` | Burp : `POST /rest/user/login` avec `"email":"admin@juice-sh.op'--"` → réponse **200 + jeton JWT admin** | M1 — SQLi login |
| `Capture d'écran 2026-11-18 164537.png` | Pop-up `alert('xss')` déclenché depuis la page du shop | M3 — XSS |
| `Capture d'écran 2026-11-18 164551.png` | Burp : `POST /api/Users` — e-mail contenant `<iframe src="javascript:alert('xss')">` → compte créé (XSS **stockée**) | M3 — XSS stockée |

**Candidate idéale pour la remise :** `160823` — requête modifiée ET résultat (le jeton admin)
sur une seule capture. Alternative : `155531` + `155543` en paire (requête UNION → données extraites).

## Phrase d'explication — exemple à adapter (ne pas recopier tel quel)

> En injectant `' --` dans le champ e-mail, ma saisie ferme la chaîne de la condition SQL et
> commente le test du mot de passe : l'application valide une identité sans mot de passe car elle
> colle mes données au code de sa requête. Défense : **requête paramétrée** (la saisie ne peut
> plus changer le sens de la requête) + compte SQL aux droits minimaux.

## Reste à faire

- [x] **Texte de remise prêt** : [`remise-moodle.md`](remise-moodle.md) (option SQLi login recommandée,
      phrase d'explication à reformuler avec tes mots + alternative UNION SELECT)
- [ ] Choisir LA capture et rédiger la phrase (mécanisme + défense) dans mes mots
- [ ] *(Bonus)* Captures de la finale BeEF si réalisée (hook chargé, action exécutée chez le binôme)
- [ ] *(Bonus M2 rapide)* Hash MD5 retrouvé en clair (dictionnaire/rainbow) + pourquoi c'est si rapide
