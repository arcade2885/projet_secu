# Ressources TP5 : cible du lab (mode CTF)

> Tout ce qu'il faut pour faire tourner le TP. Tout reste **local**, rien n'est exposé au réseau.

## Lancer la cible

```bash
docker compose up -d        # puis http://127.0.0.1:3001
docker compose down         # pour arrêter
```

La cible est **OWASP Juice Shop**, une application web volontairement vulnérable, servie uniquement sur
`127.0.0.1`. Première fois : l'image se télécharge, puis l'appli est prête en une quinzaine de secondes.

Chacun lance **sa propre** instance (Juice Shop est mono-utilisateur).

**Vous venez du TP4 ?** Même image, donc rien à retélécharger. Lancez bien cette cible (mode `ctf`) :
celle du TP4 est en `unsafe` et n'affiche aucun flag code. Si le Juice Shop du TP4 tourne encore,
arrêtez-le d'abord (`docker compose down` dans son dossier) : les deux utilisent le port `3001`.

## Mode compétition (flags)

Le `docker-compose.yml` fixe `NODE_ENV=ctf` : quand vous résolvez un défi, Juice Shop affiche un
**flag code**. Recopiez-le dans le **scoreboard de la classe**, `https://owasp.ephec-ti.be` (aussi rappelée en séance). Ne modifiez
pas la `CTF_KEY` : elle doit être identique pour tout le monde, sinon vos flags ne seront pas acceptés.

## Source et licence

- **OWASP Juice Shop**, par Bjoern Kimminich et l'OWASP Foundation. Licence **MIT**.
  Dépôt : <https://github.com/juice-shop/juice-shop>. Image officielle utilisée :
  `bkimminich/juice-shop:v20.3.0` (version figée pour la stabilité des corrigés).
- On **utilise l'image officielle** (on ne recopie pas le code source) : le crédit ci-dessus suffit au
  titre de la licence MIT.
