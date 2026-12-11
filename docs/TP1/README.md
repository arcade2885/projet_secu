# TP1 — OSINT · Notes de remise

## Ce qu'il faut rendre (devoir Moodle + dépôt Git `tp1/`)

1. **La fiche** (`tp1/fiche.md`, modèle en fin d'énoncé) :
   - trouvailles **sourcées** (tableau info / source / méthode / fuite volontaire ?) ;
   - le **profil de la cible** (qui viser, au nom de qui, quelle adresse e-mail, quand frapper,
     quels détails internes, quel portail — chaque ligne sourcée) ;
   - les **3 recommandations** pour ACME, dont **une anti-phishing** + une action pour soi.
2. **Une capture** d'un résultat marquant + la commande qui l'a produite + une phrase d'explication.
3. *(Bonus maison)* Room TryHackMe **« OhSINT »** : drapeau final + 2-3 captures de la méthode
   (alternative sans compte : un défi Gralhix).

> Le noté, c'est la **fiche sourcée**, pas les flags. Barème précis sur Moodle.

## Captures disponibles ici

| Fichier | Contenu | Usage |
|---|---|---|
| `Capture d'écran 2026-10-14 150820.png` | Code source de la page d'accueil ACME : commentaire caché `<!-- TODO (KH) retirer avant prod : ancienne sauvegarde dans /interne-old/ , flag ACME{html_source_oubliée}-->` | Mission 1 — ce qui est « visible sans être destiné à l'être ». **Candidate n°1 pour la capture de remise** (commande : `Ctrl+U` / view-source dans le navigateur). |

## Reste à faire

- [x] **Brouillon pré-rempli prêt** : [`fiche-brouillon.md`](fiche-brouillon.md) — 9/10 flags trouvés
      (dont le post-it Wi-Fi dans la photo `equipe-2024.jpg` et les métadonnées du PDF), profil de la
      cible complet, 3 recommandations rédigées. À vérifier en navigateur, reformuler, compléter :
      flag 10 (SET), mission 4 (`ephec.be`), mission 6, action personnelle.
- [ ] Recopier/adapter la fiche dans `tp1/fiche.md` du dépôt Git perso
- [ ] Tableau « profil de la cible » complété et sourcé
- [ ] 3 recommandations (dont une anti-phishing) + une action personnelle
- [ ] Phishing kit mission 6 : noter ce qui trahissait le faux portail + pourquoi MFA / gestionnaire de mots de passe protègent
- [ ] *(Bonus)* Room OhSINT

👉 Comment récupérer le flag 10 / répondre à la mission 6 chez toi : voir
[`../REPRENDRE-CAPTURES.md`](../REPRENDRE-CAPTURES.md) (section TP1).
