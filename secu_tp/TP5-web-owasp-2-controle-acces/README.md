
# TP5 · Sécurité web : contrôle d'accès et authentification

Vous auditez une instance locale d'OWASP Juice Shop, dans votre VM Kali. Au TP4, une donnée saisie pouvait devenir une instruction (l'injection). Le TP5 porte sur le **contrôle d'accès** : ce que vous avez le droit de voir et de faire une fois connecté.

## Ce que vous allez faire

Vous êtes un client ordinaire de la boutique. Vous allez : **regarder le panier d'un autre client**, **vous connecter en administrateur** sans l'être, **vous forger votre propre compte admin**, puis **passer une commande qui vous enrichit**. En option, vous pourrez aussi **réécrire votre identité** dans votre jeton de session.

Une question tout du long : *une fois connecté, qu'est-ce qui vous empêche de voir et de faire ce qui ne vous appartient pas ?*

Chaque défi porte un nom dans l'OWASP Top 10 2025. Ici, surtout **A01 Broken Access Control** (le risque n°1) et **A07 Authentication Failures**. Chacun a sa défense, et c'est le travail que vous faites en dev3.

## Deux temps : les missions ensemble, puis la compétition

L'application tourne en mode CTF : chaque défi résolu affiche un **flag code**. Au premier passage, inscrivez-vous sur le **scoreboard de la classe** (`https://owasp.ephec-ti.be`, aussi rappelée en séance) et créez une **équipe** (seul ou avec vos voisins, le nom n'a pas d'importance).

**Les missions se font ensemble.** Faites-les toutes, dans l'ordre. Le but n'est pas la vitesse, c'est que **tout le monde y arrive** : si vous bloquez, demandez à un voisin ; si vous avez terminé, aidez les autres.

**La dernière heure, c'est la compétition.** Avec les techniques du jour (plus une neuve, la **CSRF**), trouvez un **maximum de failles** sur le Score Board (il y a bien plus que les missions). En équipe, soyez **stratégiques** : répartissez-vous les défis, pas nécessaire que chacun refasse les mêmes. Classement par équipe. 

## Cadre (comme d'habitude)

Tout se passe dans votre VM, sur l'application fournie. Rejouer ces techniques sur un vrai site ou un compte qui n'est pas le vôtre est une infraction pénale (art. 550bis, 314bis), même « pour voir ». Ici, c'est permis : tout est isolé et à vous.

## Objectifs

À la fin, sur un cas qu'on vous donne, vous devez pouvoir :

1. distinguer **authentification** (prouver qui on est) et **autorisation** (ce qu'on a le droit de faire) ;
2. expliquer une faille de contrôle d'accès (IDOR, élévation de privilège) et dire **ce que le serveur aurait dû vérifier** ;
3. montrer l'impact dans le labo et proposer une défense pour chacune.

## Démarrer

```bash
docker compose up -d
```

Ouvrez `http://127.0.0.1:3001`. Le **Score Board** (`/#/score-board`) liste les défis. Créez-vous un compte client (un vrai, pas besoin d'être réaliste) : vous en aurez besoin dès la mission 1.

> **Vous venez du TP4 ?** Même image, rien à retélécharger. Mais lancez bien **cette** cible (mode ctf) : celle du TP4 est en `unsafe` et n'affiche aucun flag code. Si le Juice Shop du TP4 tourne encore, arrêtez-le d'abord (`docker compose down` dans son dossier) : les deux utilisent le port 3001.

## Mission 1 · Regarder le panier d'un autre client

Chaque panier porte un numéro, et l'application vous montre le vôtre. Rien ne garantit qu'elle vérifie, à chaque requête, que ce panier est bien le vôtre.

1. Connectez-vous, mettez un produit dans votre panier.
2. Dans les DevTools du navigateur, onglet **Session Storage**, trouvez la valeur numérique `bid` (l'identifiant de votre panier).
3. Changez-la (ajoutez ou retirez 1), puis ouvrez la page panier. Rechargez (F5) si besoin.

> **Fini quand** le flag code s'affiche dans votre Juice Shop, et que vous savez dire quel contrôle manquait côté serveur.

**Défense.** Le serveur doit vérifier, à chaque requête, que l'objet demandé appartient à l'utilisateur connecté. Un identifiant venu du client ne prouve rien : c'est au serveur de décider, jamais au navigateur. On appelle ça une IDOR (Insecure Direct Object Reference), un cas classique de A01.

## Mission 2 · Se connecter en administrateur

La boutique a un administrateur. Vous allez entrer dans son compte sans aucune injection, juste parce que ce compte est mal protégé.

1. Trouvez l'adresse e-mail de l'administrateur (les avis sur les produits affichent l'e-mail de leur auteur, et le domaine de la boutique est partout).
2. Essayez de vous connecter. Remarquez que l'application ne limite pas le nombre de tentatives : rien ne vous empêche d'en enchaîner beaucoup.
3. Le mot de passe de l'admin est faible. Automatisez les tentatives avec **ffuf** (fourni par Kali) contre le point de connexion, en puisant dans une liste de mots de passe courants comme `rockyou` :

   ```bash
   # rockyou est dans /usr/share/wordlists/ (au besoin : gunzip -k rockyou.txt.gz)
   ffuf -w /usr/share/wordlists/rockyou.txt -X POST \
     -u http://127.0.0.1:3001/rest/user/login \
     -H 'Content-Type: application/json' \
     -d '{"email":"admin@juice-sh.op","password":"FUZZ"}' \
     -mc 200 -fr 'Invalid email or password'
   ```

   `FUZZ` prend tour à tour chaque mot de la liste ; le login est en JSON, d'où l'en-tête `Content-Type`. La tentative qui renvoie `200` (et non le message « Invalid email or password ») vous donne le mot de passe. Aucun rate limiting ne vous freine.

> **Fini quand** vous êtes connecté avec le compte administrateur.

**Défense (A07).** Deux fautes se cumulent : un mot de passe faible, et l'absence de **rate limiting** (limiter les tentatives). On impose une politique de mot de passe, on limite et on ralentit les tentatives, on ajoute une **MFA**, et on ne laisse jamais un compte par défaut. Côté stockage, le mot de passe se range haché, lent et salé (bcrypt, argon2), comme vu au TP4.

## Mission 2b (pour tous) · Rester admin avec votre propre compte

Vous avez le mot de passe de l'admin. Mais s'il le change, vous perdez tout. Un attaquant s'assure donc de **garder** son accès : ici, vous allez vous fabriquer **votre propre** compte administrateur.

1. Déconnectez-vous. Créez un nouveau compte, mais interceptez dans Burp la requête d'inscription (`POST /api/Users`).
2. Dans le corps JSON, ajoutez le champ `"role": "admin"`, puis laissez passer la requête.
3. Connectez-vous avec ce nouveau compte : il est administrateur, et il est à vous.

> **Fini quand** un compte que vous venez de créer possède les droits d'administration.

**Défense.** Le serveur ne doit jamais recopier en bloc les champs envoyés par le client (*mass assignment*). Un champ sensible comme `role` se fixe côté serveur, jamais depuis la requête : on liste en blanc les seuls champs acceptés à l'inscription. ATT&CK : se créer un compte pour garder la main, c'est **T1136 Create Account** (tactique Persistence). On pourrait aussi évoquer **T1078 Valid Accounts** / Defense Evasion (agir via un compte légitime n'alerte personne), mais dans ce labo sans détection, c'est surtout théorique.

## Rappel (TP4) · La page d'administration

Vous y êtes déjà allés au TP4 : connecté en admin (SQL injection), vous avez ouvert `/#/administration` pour la mission XSS. Pas besoin de refaire l'exercice, mais retenez le point de contrôle d'accès.

Cette page n'était pas *protégée*, seulement *cachée* (retirée du menu). Son code part dans le navigateur de tout le monde, et la seule barrière est un **guard Angular côté client** qui lit votre rôle dans le jeton. Cacher une page, c'est de la **security by obscurity**, pas un contrôle d'accès : l'autorisation se vérifie **par rôle, côté serveur**, sur chaque ressource (deny by default).

## Mission 3 · Passer une commande qui vous enrichit

Jusqu'ici, des contrôles d'accès. Ici, une faille de **logique métier** : l'application fait confiance aux valeurs que vous envoyez (quantité, prix) sans vérifier qu'elles ont un sens.

1. Ajoutez un produit à votre panier.
2. Dans Burp, interceptez la requête `/api/BasketItems` et remplacez la quantité par une valeur **négative** (par exemple `-100`). Le site l'interdit à l'écran, mais l'API l'accepte.
3. Passez la commande : son **total devient négatif**.

> **Fini quand** la commande part avec un total négatif (le flag code s'affiche).

**Défense (A06 Insecure Design).** Le validateur de type ne suffit pas (un nombre est bien un nombre) : il faut vérifier la **règle métier** côté serveur, quantité > 0 et total >= 0. Ne jamais faire confiance à une quantité ou un montant venus du client. C'est un défaut de **conception**, pas un oubli d'échappement.

## En compétition · Déposer un produit dans le panier d'un autre (HPP)

> Défi de compétition (dernière heure), pas une mission du tronc. Sert aussi de **repli** si Payback Time ne passe pas.

Le serveur vérifie bien que le panier est le vôtre. Vous allez contourner cette vérification en **brouillant** la requête.

1. Dans Burp, observez la requête qui ajoute un produit à votre panier (`POST /api/BasketItems`). Notez votre `BasketId` et votre jeton d'autorisation.
2. Rejouez-la vers le panier d'un autre (`BasketId` différent) : refusé, ce n'est pas le vôtre.
3. Mettez **deux fois** le paramètre `BasketId` dans le corps : le vôtre d'abord, celui de la cible ensuite. La validation lit l'un, l'enregistrement utilise l'autre.

> **Fini quand** un produit apparaît dans un panier qui n'est pas le vôtre.

**Défense.** C'est une **HTTP Parameter Pollution** : deux paramètres de même nom, interprétés différemment par le validateur et par le code qui agit. Rejeter les paramètres dupliqués, et surtout contrôler l'accès au niveau de l'objet (ce panier appartient-il à cet utilisateur ?), pas sur un identifiant recopié depuis la requête.

## En compétition · Changer le nom d'un autre utilisateur (CSRF)

> Défi de compétition, et une **technique neuve**. Jusqu'ici, c'est **vous** qui envoyiez la requête trafiquée. Avec une **CSRF** (Cross-Site Request Forgery), c'est **un autre site** qui fait envoyer la requête par **votre** navigateur, à votre insu, en profitant de votre session déjà ouverte sur la boutique.

1. Repérez la page de profil **rendue côté serveur** (`http://127.0.0.1:3001/profile`) : un `POST` avec un champ `username`, **sans jeton anti-CSRF**.
2. Sur **`htmledit.squarefree.com`** (le défi n'accepte que cette origine), écrivez une page qui **soumet toute seule** un formulaire vers cette URL, avec un nouveau `username`.
3. Restez connecté à la boutique, ouvrez la page : votre navigateur poste la requête avec votre cookie de session, et votre nom change.

> **Fini quand** votre nom a changé via une requête venue de l'autre site.

**À savoir.** Le cookie de session est en `SameSite=Lax` : souvent le navigateur refuse de l'envoyer vers un autre site, et l'attaque échoue. Si ça bloque, **reconnectez-vous juste avant** d'essayer (un cookie tout frais passe parfois), ou demandez-moi un réglage du navigateur. La vraie faille est ailleurs : **aucun jeton anti-CSRF** ne protège l'action.

**Défense.** Le vrai correctif est un **jeton anti-CSRF** imprévisible, lié à la session, exigé pour toute action sensible : le site attaquant ne peut pas le deviner. En appui : cookies `SameSite=Strict` et `Secure`, vérification de l'en-tête `Origin`/`Referer`. Ne jamais compter sur le seul cookie de session.

## En option · Forger votre identité dans le jeton

Quand vous vous connectez, l'application vous donne un **JWT** : un jeton qui dit qui vous êtes. Le navigateur le renvoie à chaque requête, et l'application le croit.

Ce jeton n'est que du **base64**, pas du chiffrement : on peut l'ouvrir, changer l'e-mail, neutraliser la signature (`alg:none`). Une application qui ne vérifie pas la signature accepte alors un jeton que personne n'a signé. Pour essayer : **décodez votre jeton sur [jwt.io](https://jwt.io)** et **forgez-le avec l'extension JWT Editor de Burp**.

> À retenir pour l'examen : un jeton de session doit être **signé** et sa signature **vérifiée** côté serveur ; un jeton `alg:none` (sans signature) doit être rejeté ; on ne met jamais de secret dans un jeton, il est lisible par tous.

## Deux catégories de plus à nommer (A10, A02)

Deux défis à 1 étoile, deux catégories à nommer vite fait pour compléter le Top 10 du jour :

- **Un message d'erreur trop bavard (A10).** Visitez une route qui n'existe pas, par exemple `http://127.0.0.1:3001/rest/qwertz`. L'application renvoie une erreur avec des détails internes. Une application en production ne montre jamais sa plomberie au client (c'est la nouvelle catégorie 2025, Mishandling of Exceptional Conditions).
- **Un endpoint de métriques exposé (A02 Security Misconfiguration).** Ouvrez `http://127.0.0.1:3001/metrics`. Ces données de supervision ne devraient pas être accessibles sans contrôle : un service interne laissé exposé, c'est une erreur de configuration.

## La défense, en un tableau

Les attaques du jour ont la même racine : l'application a fait confiance à une valeur fournie par le client (un identifiant, un champ, un jeton) au lieu de la vérifier.

| Attaque | Ce qui l'a permise | La défense (côté dev) |
|---|---|---|
| Voir le panier d'un autre (IDOR) | un identifiant venu du client suffit à accéder à l'objet | vérifier côté serveur que l'objet appartient à l'utilisateur, à chaque requête |
| Connexion admin (mot de passe faible) | mot de passe faible + aucune limite de tentatives | politique de mot de passe, rate limiting, MFA, pas de compte par défaut |
| Compte admin fabriqué (mass assignment) | le serveur recopie un champ `role` envoyé par le client | liste blanche des champs acceptés, `role` fixé côté serveur |
| Zone d'administration (privilège vertical) | une page cachée côté client prise pour un contrôle | contrôle de rôle côté serveur, deny by default |
| Commande truquée (logique métier, A06) | quantité négative acceptée, total négatif | valider la règle métier côté serveur (quantité > 0, total >= 0) |
| Jeton forgé (JWT) | signature non vérifiée (`alg:none`) | signer et vérifier le jeton, rejeter `none`, aucun secret dans le jeton |

Le contrôle d'accès se décide **côté serveur**, en refusant par défaut, et en revérifiant à chaque requête : c'est ce que votre cours de développement demande déjà.

## Remise Moodle et examen

Remettez, pour une des missions, une capture du moment clé (la requête modifiée ou la valeur changée), son résultat, et une phrase qui explique le mécanisme et sa défense. Les captures du scoreboard sont un plus. On veut une explication, pas un flag.

Pour l'examen : distinguer authentification et autorisation, expliquer une IDOR et une élévation de privilège, dire ce que le serveur aurait dû vérifier, et à quoi sert la signature d'un jeton. Les payloads et les menus ne sont pas à apprendre par cœur.

