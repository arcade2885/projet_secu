#!/usr/bin/env python3
"""Codes CTF de l'examen — outil PROF uniquement (à ne jamais montrer aux étudiants).

Juice Shop v20 en mode CTF affiche, pour chaque défi résolu, le code :

    HMAC_SHA1(CTF_KEY, nom_affiche_du_defi)      # lib/utils.ts: ctfFlag()

Le `CTF_KEY` est celui passé en variable d'environnement au conteneur (voir
docker-compose.yml). Changer la clé à chaque session => codes différents à chaque
examen : les copies de l'année précédente ou d'un autre groupe ne servent plus à rien.

Usage :
    export EXAM_CTF_KEY='une-cle-longue-et-aleatoire'   # même valeur que pour docker compose up
    python3 juice_ctf_codes.py                            # codes des 3 défis de la partie D
    python3 juice_ctf_codes.py --key maCle "Login Admin"  # ou noms arbitraires

Vérification une fois par session (2 min) : résoudre le défi D1 sur l'instance de test
et comparer le code affiché avec celui calculé ici. Si identiques, tout est bon.
"""
import argparse
import hashlib
import hmac
import os

# Noms EXACTS (colonne `name` de data/static/challenges.yml v20.3.0) des défis demandés :
DEFS_EXAM = {
    "D1 — SQLi login admin": "Login Admin",
    "Bonus a — panier d'un autre (IDOR/HPP)": "Manipulate Basket",
    "Bonus b — quantité négative (logique métier)": "Payback Time",
}


def ctf_code(key: str, challenge_name: str) -> str:
    return hmac.new(key.encode(), challenge_name.encode(), hashlib.sha1).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--key", default=os.environ.get("EXAM_CTF_KEY"),
                    help="valeur de CTF_KEY (défaut : variable d'environnement EXAM_CTF_KEY)")
    ap.add_argument("names", nargs="*", help="noms de défis supplémentaires")
    args = ap.parse_args()

    if not args.key:
        raise SystemExit("Donne la clé via --key ou EXAM_CTF_KEY (la même que pour docker compose up).")

    print(f"CTF_KEY = {args.key!r}\n")
    for label, name in DEFS_EXAM.items():
        print(f"{label:45s} | nom='{name}' -> code : {ctf_code(args.key, name)}")
    for name in args.names:
        print(f"{'(ad hoc)':45s} | nom='{name}' -> code : {ctf_code(args.key, name)}")


if __name__ == "__main__":
    main()
