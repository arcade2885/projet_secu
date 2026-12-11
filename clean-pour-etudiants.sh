#!/usr/bin/env bash
# =============================================================================
# clean-pour-etudiants.sh — enlève du dépôt TOUT ce qui est réservé au prof :
# docs de préparation, barème, corrigé, scripts d'audit et de génération des
# réponses, fiches de session. Ce qui reste = de quoi faire tourner le labo
# (docker-compose + cibles) + ce que l'étudiant a le droit de lire (sujet,
# aide-mémoire).
#
# Modes :
#   bash clean-pour-etudiants.sh                    copie propre dans ../examen-etudiants (défaut)
#   bash clean-pour-etudiants.sh --dry-run          montre ce qui serait enlevé, ne touche à rien
#   bash clean-pour-etudiants.sh --sur-place        supprime DANS CE dépôt (archive .tar.gz avant)
#   bash clean-pour-etudiants.sh --out /chemin      autre destination que le dossier par défaut
#   bash clean-pour-etudiants.sh --remplacer        écrase une copie déjà produite (relances)
#   bash clean-pour-etudiants.sh --retirer-init-sql enlève aussi lab/cibles/db/init.sql
#
# Pourquoi une copie par défaut : le dépôt est un clone git. Supprimer un fichier
# ne le supprime PAS de l'historique (`git show HEAD~1:solution/corrige.md` le
# ressort). La copie sans `.git` est donc le seul nettoyage vraiment net à donner
# aux étudiants ; --sur-place sert sur la VM, en sachant que `.git/` garde tout.
# =============================================================================
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
OUT="$SRC/../examen-etudiants"
DRY=0 ; INPLACE=0 ; WITH_INIT=0 ; REPLACE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run|-n) DRY=1 ;;
        --sur-place)  INPLACE=1 ;;
        --remplacer|-f) REPLACE=1 ;;
        --out)        OUT="${2:?--out attend un dossier}"; shift ;;
        --retirer-init-sql) WITH_INIT=1 ;;
        -h|--help)    sed -n '2,21p' "$0"; exit 0 ;;
        *) echo "Option inconnue : $1 (voir --help)" >&2; exit 2 ;;
    esac
    shift
done
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac   # --out relatif = relatif au répertoire courant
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
lab/make_variante.sh
lab/make_pcaps.py
lab/juice_ctf_codes.py
lab/check-examen.sh
lab/check-corrige.sh
"
# Générés par les scripts prof : correctifs de la session en cours (chmod 600, non poussés).
PROF_GLOBS="lab/fiche-session-*.txt lab/fiche-variance-*.txt lab/.site-orig"
if [ "$WITH_INIT" -eq 1 ]; then
    # Le compte applicatif et le secret de B2 y sont en clair (ainsi que le mot de passe root).
    PROF_GLOBS="$PROF_GLOBS lab/cibles/db/init.sql"
fi

# --- ce qui DOIT rester (sinon le labo ne démarre plus / l'étudiant n'a plus d'énoncé) ---------
NEEDED="02-sujet.md 04-aide-memoire-commandes.md lab/docker-compose.yml lab/conf/my.cnf \
        lab/cibles/db/init.sql lab/cibles/site/index.html lab/cibles/smb/public/policy.txt"
if [ "$WITH_INIT" -eq 1 ]; then
    NEEDED="${NEEDED//lab\/cibles\/db\/init.sql/}"   # retiré exprès : ne pas le signaler comme un manque
fi

list_targets() {   # $1 = racine à nettoyer ; affiche les chemins relatifs présents à supprimer
    local root="$1" f g n
    for f in $PROF_FILES; do
        # Lui-même est traité hors de cette liste : ses motifs de contrôle citent les mots de passe du
        # labo, il ne doit donc rester nulle part. Copie -> retiré de la copie ; --sur-place -> archivé
        # puis effacé en tout dernier (bash relit son propre fichier pendant qu'il tourne).
        [ "$f" = "clean-pour-etudiants.sh" ] && continue
        [ -e "$root/$f" ] && echo "$f"
    done
    for g in $PROF_GLOBS; do
        for n in $(ls -d $root/$g 2>/dev/null || true); do echo "${n#"$root"/}"; done
    done
}

echo "=== Nettoyage du dépôt pour les étudiants ==="
echo "Dépôt source : $SRC"
if [ "$INPLACE" -eq 1 ]; then
    DEST="$SRC"
    echo "Mode         : SUPPRESSION SUR PLACE (l'historique git de ce clone conserve tout — cf. rappel final)"
    echo "             Ce poste ne pourra plus préparer de session (make_session.sh, check-*.sh et"
    echo "             make_pcaps.py partent) : préparer la session AVANT, nettoyer APRÈS."
    echo "             Ce script s'efface aussi en fin de course (il énumère les mots de passe du labo),"
    echo "             après avoir été archivé."
else
    DEST="$OUT"
    echo "Mode         : copie propre (sans .git) vers $DEST"
fi
[ "$DRY" -eq 1 ] && echo "             --dry-run : rien ne sera écrit ni supprimé"
echo ""

targets="$(list_targets "$SRC")"
if [ -z "$targets" ]; then
    echo "Aucun fichier réservé au prof dans ce dépôt : il ne reste qu'à produire l'arbre sans .git."
else
    echo "--- Ce qui est réservé au prof et va disparaître ---"
    printf '%s\n' "$targets" | sed 's/^/  x /'
    echo "  ($(printf '%s\n' "$targets" | wc -l) fichier(s)/dossier(s))"
fi

if [ "$DRY" -eq 1 ]; then
    echo ""
    echo "--dry-run : arrêt ici."
    exit 0
fi

# --- archive de sécurité AVANT toute suppression ---------------------------------------------
if [ "$INPLACE" -eq 1 ]; then
    ARCHIVE="$SRC/../prof-sauvegarde-$(date +%Y%m%d-%H%M%S).tar.gz"
    { printf '%s\n' "$targets"; echo "clean-pour-etudiants.sh"; } > "$TMP_LIST"
    tar czf "$ARCHIVE" -C "$SRC" --files-from "$TMP_LIST"
    echo ""
    echo "Archive de tout ce qui est supprimé : $ARCHIVE"
    echo "  pour retrouver un fichier : tar xzf $(basename "$ARCHIVE") <chemin/dans/larchive>"
fi

# --- copie (mode par défaut) puis suppression --------------------------------------------------
if [ "$INPLACE" -eq 0 ]; then
    case "$DEST" in
        "$SRC"|"$SRC"/*) echo "⚠ --out doit être HORS du dépôt (copie en cours d'écriture sur elle-même)." >&2; exit 1 ;;
    esac
    # Relance possible (make_session.sh régénère la copie à chaque session) : --remplacer n'écrase que
    # ce QUE CE SCRIPT a produit (fichier marqueur) ou un dossier vide — jamais un arbre au hasard.
    if [ -e "$DEST" ]; then
        produite_ici=0
        if [ -f "$DEST/.copie-etudiants" ]; then produite_ici=1; fi
        if [ -z "$(ls -A "$DEST" 2>/dev/null)" ]; then produite_ici=1; fi
        if [ "$REPLACE" -eq 1 ] && [ "$produite_ici" -eq 1 ]; then
            rm -rf "$DEST" ; echo "Copie précédente remplacée (--remplacer)"
        else
            echo "" >&2
            echo "⚠ $DEST existe déjà et n'a pas été produite ici — --out /chemin/vide, ou --remplacer." >&2
            exit 1
        fi
    fi
    mkdir -p "$DEST"
    # tar plutôt que cp : on exclut .git (l'historique contient corrigé + barème + fiches) et les
    # fiches de session, qui ne sont même pas copiées avant d'être supprimées de la copie.
    ( cd "$SRC" && tar cf - --exclude=./.git --exclude='./lab/fiche-*.txt' . ) | ( cd "$DEST" && tar xf - )
    echo "Copie distribuée aux étudiants — produite $(date '+%Y-%m-%d %H:%M') par clean-pour-etudiants.sh" \
        > "$DEST/.copie-etudiants"
    echo ""
    echo "Copie créée dans $DEST (sans dossier .git)"
fi

while IFS= read -r f; do if [ -n "$f" ]; then rm -rf "${DEST:?}/$f"; fi; done <<< "$targets"
rmdir "$DEST/solution" 2>/dev/null || true   # dossier vide une fois le corrigé parti
# Le script ne reste jamais sur un poste étudiant : ses motifs de contrôle citent les mots de passe du labo.
if [ "$INPLACE" -eq 0 ]; then rm -f "$DEST/clean-pour-etudiants.sh"; fi

# --- contrôle : plus aucun fichier prof, tout ce qui est nécessaire est présent ---------------
echo ""
echo "--- Contrôle du résultat ---"
fail=0
left="$(list_targets "$DEST")"
if [ -z "$left" ]; then echo "  [OK] aucun fichier réservé au prof ne subsiste"; else
    echo "  [!!] encore présent : $(printf '%s ' $left)"; fail=1
fi
if [ "$INPLACE" -eq 0 ]; then
    if [ -e "$DEST/clean-pour-etudiants.sh" ]; then
        echo "  [!!] clean-pour-etudiants.sh est resté dans la copie — il énumère les mots de passe du labo"; fail=1
    else
        echo "  [OK] clean-pour-etudiants.sh absent de la copie (il cite les mots de passe du labo)"
    fi
else
    echo "  [..] ce script s'effacera lui-même en toute fin de course (même raison)"
fi
missing=""
for f in $NEEDED; do [ -e "$DEST/$f" ] || missing="$missing $f"; done
if [ -z "$missing" ]; then echo "  [OK] énoncé, aide-mémoire et fichiers du labo intacts"
else echo "  [!!] manquant(s) :$missing — le labo ou le sujet ne fonctionneront pas"; fail=1; fi

# Les deux documents gardés ne doivent contenir AUCUNE réponse du labo.
leak="$(grep -nEi 'enumR0ot|BaK-2024|HrApp-2024|Acme-Virement7|npeeters|ACME\{|10\.9\.0\.2|ns\.attacker|604800|Summer2024|CTF_KEY *= *[0-9a-f]' \
        "$DEST/02-sujet.md" "$DEST/04-aide-memoire-commandes.md" 2>/dev/null || true)"
if [ -z "$leak" ]; then echo "  [OK] sujet + aide-mémoire : aucune valeur du corrigé"
else echo "  [!!] valeur de réponse dans un document laissé aux étudiants :"; printf '%s\n' "$leak" | sed 's/^/       /'; fail=1; fi

# Le labo doit encore pouvoir démarrer : on ne valide le compose que si docker compose répond vraiment
# (le CLI peut être installé sans démon ni plugin : ce n'est pas un défaut du nettoyage).
if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1 \
   && [ -f "$DEST/lab/docker-compose.yml" ]; then
    if ( cd "$DEST/lab" && EXAM_CTF_KEY=dummy-pour-valider docker compose config -q ) 2>/dev/null; then
        echo "  [OK] lab/docker-compose.yml toujours valide (docker compose config)"
    else
        echo "  [!!] 'docker compose config' échoue dans $DEST/lab — le labo ne démarrera pas"
        fail=1
    fi
else
    echo "  [..] docker compose indisponible ici : compose non validé (à refaire sur la VM)"
fi

echo ""
if [ "$fail" -eq 0 ]; then
    if [ "$INPLACE" -eq 1 ]; then echo "DÉPÔT NETTOYÉ SUR PLACE : $DEST"; else echo "COPIE PRÊTE À DONNER : $DEST"; fi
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
if [ "$INPLACE" -eq 1 ]; then
    echo ""
    echo "--- Rappel git (important si ce clone est visible des étudiants) ---"
    echo "  L'historique garde les fichiers supprimés : 'git log --oneline -- solution/corrige.md' les ressort."
    echo "  Deux issues :"
    echo "    1. poste étudiant vraiment vierge -> partir d'une copie sans historique, générée depuis le"
    echo "       dépôt prof (celui-ci va s'auto-effacer) : bash clean-pour-etudiants.sh --out /home/kali/examen-etudiants"
    echo "       (ou, sur ce clone : rm -rf .git — mais 'git pull' ne marchera plus dessus)"
    echo "    2. garder le dépôt prof tel quel et ne donner que la copie : c'est le mode par défaut."
fi

# Code de sortie : 0 = tout est vert ; 1 = nettoyage effectué mais un contrôle est passé au rouge.
CODE=0 ; if [ "$fail" -ne 0 ]; then CODE=1; fi
# Tout est affiché : en --sur-place, le script s'efface en dernier (il énumère les mots de passe du labo).
if [ "$INPLACE" -eq 1 ]; then rm -f "$DEST/clean-pour-etudiants.sh"; fi
exit $CODE
