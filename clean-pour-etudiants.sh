#!/usr/bin/env bash
# =============================================================================
# clean-pour-etudiants.sh — prépare LE clone tel quel pour les étudiants.
#
# Un seul mode : il nettoie le dépôt EN PLACE (pas de copie à côté, pas de
# second dossier à expliquer). Ce qui reste = ce que l'étudiant a le droit de
# lire (sujet, aide-mémoire) + tout ce qui fait tourner le labo.
#
#   bash clean-pour-etudiants.sh                    nettoie le dépôt sur place (après archive)
#   bash clean-pour-etudiants.sh --dry-run          montre ce qui part, ne touche à rien
#   bash clean-pour-etudiants.sh --retirer-init-sql enlève aussi lab/cibles/db/init.sql
#
# Il supprime AUSSI le dossier .git : dans un clone, effacer un fichier ne
# l'efface pas de l'historique (`git show HEAD~1:solution/corrige.md` le rend en
# une seconde). Sans .git, plus rien de prof n'est accessible sur ce poste — et
# `git pull` n'y fonctionnera plus : c'est voulu. Pour repartir d'un dépôt prof
# complet, restaurer l'archive créée ici (ou re-cloner depuis GitHub).
#
# À lancer APRÈS la préparation de session (make_session.sh) : le nettoyage fait
# partir make_session.sh, check-*.sh et make_pcaps.py, donc un poste nettoyé ne
# peut plus préparer de session.
# =============================================================================
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
DRY=0 ; WITH_INIT=0

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run|-n) DRY=1 ;;
        --retirer-init-sql) WITH_INIT=1 ;;
        -h|--help)    sed -n '2,24p' "$0"; exit 0 ;;
        *) echo "Option inconnue : $1 (voir --help)" >&2; exit 2 ;;
    esac
done
TMP_LIST="$(mktemp)" ; trap 'rm -f "$TMP_LIST"' EXIT

# --- ce qui est réservé au prof ---------------------------------------------------------------
# Docs/outil : tout ce qui explique le montage, note la copie ou fabrique les réponses.
PROF_FILES="
README.md
01-environnement.md
03-bareme.md
solution/corrige.md
.gitignore
clean-pour-etudiants.sh
lab/prep-vm.sh
lab/make_session.sh
lab/make_pcaps.py
lab/juice_ctf_codes.py
lab/check-examen.sh
lab/check-corrige.sh
"
# Générés par les scripts prof : correctifs de la session en cours (chmod 600, non poussés).
PROF_GLOBS="lab/fiche-session-*.txt"
if [ "$WITH_INIT" -eq 1 ]; then
    # Le compte applicatif et le mot de passe de sauvegarde de B2 y sont en clair (avec le root MySQL).
    PROF_GLOBS="$PROF_GLOBS lab/cibles/db/init.sql"
fi

# --- ce qui DOIT rester (sinon le labo ne démarre plus / l'étudiant n'a plus d'énoncé) ---------
NEEDED="02-sujet.md 04-aide-memoire-commandes.md lab/docker-compose.yml lab/conf/my.cnf \
        lab/cibles/db/init.sql lab/cibles/site/index.html lab/cibles/smb/public/policy.txt"
if [ "$WITH_INIT" -eq 1 ]; then
    NEEDED="${NEEDED//lab\/cibles\/db\/init.sql/}"   # retiré exprès : ne pas le signaler comme un manque
fi

list_targets() {   # affiche les chemins relatifs (dans $SRC) à supprimer
    local f g n
    for f in $PROF_FILES; do
        # Lui-même est traité hors de cette liste : ses motifs de contrôle citent les mots de passe du
        # labo, il ne doit donc rester nulle part. Il est archivé, puis effacé en tout dernier
        # (bash relit son propre fichier pendant qu'il tourne).
        [ "$f" = "clean-pour-etudiants.sh" ] && continue
        [ -e "$SRC/$f" ] && echo "$f"
    done
    for g in $PROF_GLOBS; do
        for n in $(ls -d "$SRC"/$g 2>/dev/null || true); do echo "${n#"$SRC"/}"; done
    done
}

echo "=== Nettoyage du clone pour les étudiants ==="
echo "Dépôt          : $SRC"
echo "Mode           : sur place — le dossier que reçoivent les étudiants EST ce dépôt"
echo "               .git sera supprimé (l'historique contient corrigé, barème et fiches)."
echo "               Ce poste ne pourra plus préparer de session ni faire 'git pull' :"
echo "               préparer AVANT, nettoyer APRÈS ; repartir de l'archive si besoin."
[ "$DRY" -eq 1 ] && echo "               --dry-run : rien ne sera écrit ni supprimé"
echo ""

targets="$(list_targets)"
if [ -z "$targets" ]; then
    echo "Aucun fichier réservé au prof dans ce dépôt (déjà nettoyé ?)."
else
    echo "--- Ce qui est réservé au prof et va disparaître ---"
    printf '%s\n' "$targets" | sed 's/^/  x /'
    echo "  ($(printf '%s\n' "$targets" | wc -l) fichier(s)/dossier(s))"
fi
if [ -e "$SRC/.git" ]; then
    echo "  x .git/  (tout l'historique : chaque version du corrigé et des fiches)"
else
    echo "  (.git déjà absent — ce clone est déjà vierge d'historique)"
fi

if [ "$DRY" -eq 1 ]; then
    echo ""
    echo "--dry-run : arrêt ici."
    exit 0
fi

# --- archive de sécurité AVANT toute suppression ---------------------------------------------
# Tout ce qui est supprimé (sauf .git, qui vit sur GitHub) part dans une archive HORS du dépôt :
# c'est le seul moyen de récupérer les outils prof sur un poste nettoyé.
ARCHIVE="$SRC/../prof-sauvegarde-$(date +%Y%m%d-%H%M%S).tar.gz"
{ printf '%s\n' "$targets"; echo "clean-pour-etudiants.sh"; } > "$TMP_LIST"
if [ -n "$targets" ]; then
    tar czf "$ARCHIVE" -C "$SRC" --files-from "$TMP_LIST"
    echo ""
    echo "Archive de tout ce qui est supprimé : $ARCHIVE"
    echo "  récupérer les outils prof : tar xzf $(basename "$ARCHIVE") -C $SRC"
else
    rm -f "$ARCHIVE"   # rien à archiver, ne pas laisser un .tar.gz vide traîner dans le home
fi

# --- suppression -------------------------------------------------------------------------------
while IFS= read -r f; do if [ -n "$f" ]; then rm -rf "${SRC:?}/$f"; fi; done <<< "$targets"
rmdir "$SRC/solution" 2>/dev/null || true   # dossier vide une fois le corrigé parti
rm -rf "${SRC:?}/.git"

# --- contrôle : plus aucun fichier prof, tout ce qui est nécessaire est présent ---------------
echo ""
echo "--- Contrôle du résultat ---"
fail=0
left="$(list_targets)"
if [ -z "$left" ]; then echo "  [OK] aucun fichier réservé au prof ne subsiste"; else
    echo "  [!!] encore présent : $(printf '%s ' $left)"; fail=1
fi
if [ -e "$SRC/.git" ]; then
    echo "  [!!] .git est encore là — l'historique rend le corrigé accessible ('git show HEAD~1:solution/corrige.md')"
    fail=1
else
    echo "  [OK] .git supprimé : plus d'historique, donc plus de corrigé caché dedans"
fi
missing=""
for f in $NEEDED; do [ -e "$SRC/$f" ] || missing="$missing $f"; done
if [ -z "$missing" ]; then echo "  [OK] énoncé, aide-mémoire et fichiers du labo intacts"
else echo "  [!!] manquant(s) :$missing — le labo ou le sujet ne fonctionneront pas"; fail=1; fi

# Les deux documents gardés ne doivent contenir AUCUNE réponse du labo.
leak="$(grep -nEi 'enumR0ot|BaK-2024|HrApp-2024|Acme-Virement7|npeeters|ACME\{|10\.9\.0\.2|ns\.attacker|604800|Summer2024|CTF_KEY *= *[0-9a-f]' \
        "$SRC/02-sujet.md" "$SRC/04-aide-memoire-commandes.md" 2>/dev/null || true)"
if [ -z "$leak" ]; then echo "  [OK] sujet + aide-mémoire : aucune valeur du corrigé"
else echo "  [!!] valeur de réponse dans un document laissé aux étudiants :"; printf '%s\n' "$leak" | sed 's/^/       /'; fail=1; fi

# Le labo doit encore pouvoir démarrer : on ne valide le compose que si docker compose répond vraiment
# (le CLI peut être installé sans démon ni plugin : ce n'est pas un défaut du nettoyage).
if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1 \
   && [ -f "$SRC/lab/docker-compose.yml" ]; then
    if ( cd "$SRC/lab" && EXAM_CTF_KEY=dummy-pour-valider docker compose config -q ) 2>/dev/null; then
        echo "  [OK] lab/docker-compose.yml toujours valide (docker compose config)"
    else
        echo "  [!!] 'docker compose config' échoue dans $SRC/lab — le labo ne démarrera pas"
        fail=1
    fi
else
    echo "  [..] docker compose indisponible ici : compose non validé (à refaire sur la VM)"
fi

echo ""
if [ "$fail" -eq 0 ]; then
    echo "CLONE PRÊT À ÊTRE UTILISÉ PAR LES ÉTUDIANTS : $SRC"
    echo "  les étudiants travaillent là-dedans ; l'environnement a été démarré par make_session.sh,"
    echo "  ils n'ont rien à installer ni à lancer avec docker compose eux-mêmes."
else
    echo "À VÉRIFIER AVANT DE DISTRIBUTER (voir les [!!] ci-dessus)."
fi

# --- ce qui reste lisible, et pourquoi ça ne casse pas la notation -----------------------------
echo ""
echo "--- Ce qui reste lisible par un étudiant (assumé, cf. §6 de 01-environnement.md) ---"
echo "  * lab/docker-compose.yml : mot de passe root MySQL, compte Samba jdoe — nécessaires au démarrage."
if [ "$WITH_INIT" -eq 0 ]; then
    echo "  * lab/cibles/db/init.sql : le mot de passe de sauvegarde de B2 en clair. --retirer-init-sql l'enlève,"
    echo "    mais alors ne plus jamais faire 'docker compose down -v' sur ce poste (base vide = B2 morte)."
fi
echo "  * un étudiant avec sudo peut lire la configuration des conteneurs en cours (donc la clé CTF de D)."
echo "    La notation repose donc sur la chaîne de preuve + l'oral, pas sur le secret des fichiers."
echo ""
echo "--- Pour repartir d'un dépôt complet après ce nettoyage ---"
if [ -n "$targets" ]; then
    echo "  tar xzf $(basename "$ARCHIVE") -C $SRC     # remplace les outils prof supprimés"
else
    echo "  rien n'a été archivé (le dépôt était déjà nettoyé) : re-cloner depuis le dépôt prof."
fi
echo "  ou, si la VM repart de l'instantané « examen-base » : re-clone + make_session.sh, tout simplement."

# Code de sortie : 0 = tout est vert ; 1 = nettoyage effectué mais un contrôle est passé au rouge.
CODE=0 ; if [ "$fail" -ne 0 ]; then CODE=1; fi
# Tout est affiché : le script s'efface en dernier (il énumère les mots de passe du labo).
rm -f "${SRC:?}/clean-pour-etudiants.sh"
exit $CODE
