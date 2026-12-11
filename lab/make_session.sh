#!/usr/bin/env bash
# =============================================================================
# make_session.sh — prépare UNE session d'examen en une commande. À lancer par le prof
# (ou pour le test blanc) après sortie du snapshot « examen-base », AVANT de distribuer
# le sujet. Déroule : clé CTF fraîche → seed aléatoire → PCAP régénérés → environnement
# démarré et attendu prêts → audit complet check-examen.sh → fiche session pour la copie prof.
#
#   cd lab && bash make_session.sh              # tout aléatoire (recommandé)
#   bash make_session.sh --seed 1234            # seed imposé (pour rejouer une session)
#   bash make_session.sh --key maCle --skip-check
#   bash make_session.sh --locked               # exige l'étanchéité réseau (VM sans sortie Internet)
#   bash make_session.sh --home /home/etudiant  # place les fichiers du sujet chez un compte étudiant dédié
#   bash make_session.sh --sans-clean           # ne nettoie PAS le dépôt en fin de course (tests, préparation)
#
# ⚠️ Étape 5/5 : par défaut le script appelle clean-pour-etudiants.sh, qui nettoie CE dépôt sur place
#    (corrigé, barème, docs de montage, scripts prof et dossier .git supprimés — après archive). Les
#    étudiants travaillent donc dans ce seul dossier. Pour préparer une autre session : restaurer
#    l'archive, ou repartir de l'instantané « examen-base » + re-clone.
#
# ⚠️ La fiche générée contient les CORRECTIFS de la session (codes CTF + réponses PCAP).
#    Elle est déplacée dans ~/examen-fiches/ par l'étape 5/5 : à sortir de la VM (impression, clé USB).
# =============================================================================
set -euo pipefail
LAB="$(cd "$(dirname "$0")" && pwd)"
cd "$LAB"

SEED="" ; KEY="" ; SKIP_CHECK=0 ; LOCKED=0 ; STUDENT_HOME="$HOME"
SANS_CLEAN=0
while [ $# -gt 0 ]; do
    case "$1" in
        --seed)       SEED="$2"; shift 2 ;;
        --key)        KEY="$2";  shift 2 ;;
        --locked)     LOCKED=1; shift ;;
        --skip-check) SKIP_CHECK=1; shift ;;
        --home)       STUDENT_HOME="$2"; shift 2 ;;
        --sans-clean) SANS_CLEAN=1; shift ;;
        *) echo "Option inconnue : $1 (--seed N | --key K | --skip-check | --locked | --home /home/compte | --sans-clean)" >&2; exit 2 ;;
    esac
done

# Le dépôt d'un poste déjà nettoyé ne contient plus ces fichiers : mieux vaut le dire ici que de
# laisser python3 répondre « No such file or directory » au milieu de la préparation.
manquants=""
for f in make_pcaps.py juice_ctf_codes.py check-examen.sh; do
    [ -e "$LAB/$f" ] || manquants="$manquants $f"
done
if [ -n "$manquants" ]; then
    echo "Dépôt incomplet$manquants — ce poste a probablement déjà été nettoyé pour les étudiants." >&2
    echo "Reprendre un dépôt prof complet :" >&2
    echo "    tar xzf ~/prof-sauvegarde-*.tar.gz -C $(dirname "$LAB")      # l'archive créée par le nettoyage" >&2
    echo "  ou re-cloner depuis le dépôt prof (VM restaurée sur « examen-base »)." >&2
    exit 1
fi

[ -n "$KEY" ]  || KEY="$(openssl rand -hex 16)"
[ -n "$SEED" ] || SEED="$(( RANDOM % 90000 + 1000 ))"
export EXAM_CTF_KEY="$KEY"

FICHE="fiche-session-$(date +%Y%m%d-%H%M%S).txt"   # secondes : deux sessions rapprochees ne s'ecrasent pas

echo "=== 1/5 Captures de la partie C (seed $SEED) ==="
ANSWERS="$(python3 make_pcaps.py --seed "$SEED" --print-answers)"
echo "$ANSWERS" | sed -n '/^{/,/^}/p'

# Les chemins cités dans le sujet (~/examen/captures, rendu dans ~/examen-rendu) sont préparés ici :
# sans cette étape, l'énoncé renvoie les étudiants vers un dossier inexistant. On repart TOUJOURS des
# captures de la session en cours (celles d'une session précédente doivent disparaître).
# Si les étudiants travaillent sur un compte dédié (§6 de 01-environnement.md), viser son home :
#   bash make_session.sh --home /home/etudiant
if [ "$STUDENT_HOME" = "$HOME" ]; then SUDO=""; else SUDO="sudo"; fi
echo "--- Placement des fichiers étudiants ($STUDENT_HOME) ---"
# Une seule invocation (éventuellement privilégiée) : dossiers + purge des anciennes captures de la
# session précédente + copie + permissions (captures lisibles, rendu inscriptible) + propriété du compte
# étudiant si ce nom de compte existe (/home/etudiant -> etudiant).
PLACE='set -e
d="$1"; shift
mkdir -p "$d/examen/captures" "$d/examen-rendu"
rm -f "$d"/examen/captures/*.pcap
cp "$@" "$d/examen/captures/"
chmod -R a+rX "$d/examen/captures"
chmod -R a+rwX "$d/examen-rendu"
owner="$(basename "$d")"
if id -u "$owner" >/dev/null 2>&1 && [ "$owner" != "$(id -un)" ]; then
    chown -R "$owner:" "$d/examen" "$d/examen-rendu"
fi'
if ! $SUDO bash -c "$PLACE" _ "$STUDENT_HOME" captures/*.pcap; then
    echo "AUCUNE capture copiée dans $STUDENT_HOME/examen/captures (lab/captures/ vide ?) — relancer sans --skip-check pour régénérer." >&2
    exit 1
fi
echo "  $(ls "$STUDENT_HOME"/examen/captures/*.pcap 2>/dev/null | wc -l) capture(s) dans $STUDENT_HOME/examen/captures"
# L'aide-mémoire de commandes est AUTORISE pendant l'examen : il est déposé à côté des captures
# (un exemplaire papier est distribué aussi — cf. §3 de 01-environnement.md). Il ne contient aucune réponse.
AIDE="$(cd "$LAB/.." && pwd)/04-aide-memoire-commandes.md"
if [ -f "$AIDE" ]; then
    $SUDO cp "$AIDE" "$STUDENT_HOME/examen/" && $SUDO chmod a+r "$STUDENT_HOME/examen/$(basename "$AIDE")" \
        && echo "  aide-mémoire déposé : $STUDENT_HOME/examen/$(basename "$AIDE")"
else
    echo "  (aide-mémoire introuvable à $(basename "$AIDE") — vérifier le dépôt ; l'exemplaire papier reste nécessaire)" >&2
fi
echo "  dossier de rendu prêt : $STUDENT_HOME/examen-rendu"

echo ""
echo "=== 2/5 Démarrage de l'environnement (clé CTF de session générée) ==="
# Client MySQL : le serveur du labo a un certificat auto-signé ; sans ça, le client de Kali échoue
# en ERROR 2026 et la partie B devient injoignable pour les étudiants (cf. conf/my.cnf).
if ! grep -q 'ssl-verify-server-cert' "$HOME/.my.cnf" 2>/dev/null; then
    cp conf/my.cnf "$HOME/.my.cnf" && echo "client MySQL configuré : $HOME/.my.cnf"
fi
docker compose up -d

echo "--- En attente de MySQL et Samba (~90 s au premier démarrage)… ---"
for _ in $(seq 1 48); do
    smb_ok=0; db_ok=0
    [ "$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{end}}' examen-smb 2>/dev/null)" = "healthy" ] && smb_ok=1
    timeout 2 bash -c '</dev/tcp/172.22.0.12/3306' 2>/dev/null && db_ok=1
    [ "$smb_ok" -eq 1 ] && [ "$db_ok" -eq 1 ] && break
    sleep 5
done
if [ "$smb_ok" -ne 1 ] || [ "$db_ok" -ne 1 ]; then
    echo "MySQL/Samba toujours pas prêts après 4 min — vérifier : docker compose ps / logs" >&2
fi

echo ""
echo "=== 3/5 Audit complet de l'environnement ==="
if [ "$SKIP_CHECK" -eq 0 ]; then
    if ! bash check-examen.sh; then
        echo "" >&2
        echo "AUDIT EN ÉCHEC — fiche session NON générée. Après correction, relancer SANS changer les paramètres :" >&2
        echo "    bash make_session.sh --seed $SEED --key \"$KEY\"" >&2
        exit 1
    fi
else
    echo "(--skip-check : audit ignoré)"
fi

if [ "$LOCKED" -eq 1 ]; then
    # Deux sondes : l'une teste DNS+sortie, l'autre une IP publique directe (une sortie qui passerait
    # en ignorant le DNS doit être détectée aussi). Les réseaux Docker du labo ne passent pas par là.
    fuite=""
    curl -m 5 -s -o /dev/null https://example.com && fuite="$fuite DNS+HTTP(example.com)"
    curl -m 5 -s -o /dev/null http://9.9.9.9/      && fuite="$fuite IP-directe(9.9.9.9)"
    if [ -n "$fuite" ]; then
        echo "" >&2
        echo "FUITRE : la VM atteint encore Internet$fuite — fiche session NON générée." >&2
        echo "Couper l'adaptateur sortant (VirtualBox : Configuration → Réseau → Câble débranché, ou" >&2
        echo "désactiver l'adaptateur NAT), puis relancer sans changer les paramètres :" >&2
        echo "    bash make_session.sh --seed $SEED --key \"$KEY\" --locked" >&2
        exit 1
    fi
    echo "Confinement réseau vérifié : aucune sortie Internet (DNS et IP directe bloqués)."
fi

echo ""
echo "=== 4/5 Fiche session (copie prof) ==="
{
    echo "==== FICHE SESSION EXAMEN — $(date '+%Y-%m-%d %H:%M') — NE PAS DIFFUSER ===="
    echo ""
    echo "Seed PCAP        : $SEED          (régénérer à l'identique : python3 make_pcaps.py --seed $SEED)"
    echo "CTF_KEY de session: $KEY"
    echo "                  (démarrage : export EXAM_CTF_KEY=\"$KEY\" && docker compose up -d)"
    echo ""
    echo "--- Codes CTF attendus (partie D) ---"
    python3 juice_ctf_codes.py
    echo ""
    echo "--- Réponses PCAP (partie C, seed $SEED) ---"
    sed -n '/^{/,/^}/p' <<<"$ANSWERS"
    echo ""
    echo "--- Rappels avant distribution du sujet ---"
    echo "  * Variante optionnelle du site ACME (partie A) : éditer cibles/site/ à la main, puis"
    echo "    docker compose restart acme-site — check-corrige.sh vérifie le profil A2 par rôle"
    echo "  * Chaîne B2 à connaître : note SMB publique it-migration-note.txt -> compte applicatif"
    echo "    hrapp (lecture seule) -> employees.system_config.backup_pw. Si la base a été créée AVANT"
    echo "    l'ajout de ce compte : docker compose down -v && docker compose up -d (mêmes paramètres)."
    echo "  * Fichiers étudiants placés dans ~/examen/captures et ~/examen-rendu"
    echo "  * Dépôt nettoyé pour les étudiants en 5/5 (sur place, .git supprimé) -- cette fiche est alors"
    echo "    déplacée dans ~/examen-fiches/. Session suivante : restaurer l'archive prof ou re-cloner."
    echo "  * Vérifier le confinement réseau (pas d'adaptateur Internet sur la VM ; cf. §3)"
    echo "  * Cette fiche = correctif de CETTE session : à archiver hors de la VM des étudiants."
} > "$FICHE"

cat "$FICHE"
chmod 600 "$FICHE"   # correctif de session : seul le prof doit pouvoir la lire
echo ""
echo "Fiche écrite dans : $LAB/$FICHE"

# --------------------------------------------------------------------------- 5/5
echo ""
echo "=== 5/5 Nettoyage du dépôt pour les étudiants ==="
# Les étudiants travaillent DANS ce clone : il est donc nettoyé sur place — corrigé, barème, docs de montage,
# scripts prof, et le dossier .git (dans un clone, l'historique rendrait chaque version du corrigé). Déclenché
# seulement ici, donc APRÈS l'audit de 3/5 : un échec de check-examen.sh sort avant la fiche et avant ceci.
CLEAN="$(cd "$LAB/.." && pwd)/clean-pour-etudiants.sh"
if [ ! -f "$CLEAN" ]; then
    echo "  clean-pour-etudiants.sh introuvable à la racine du dépôt — rien n'est nettoyé (dépôt incomplet ?)" >&2
elif [ "$SANS_CLEAN" -eq 1 ]; then
    echo "  (--sans-clean : dépôt laissé tel quel — solution/corrige.md et lab/*.sh restent lisibles)"
    echo "  ⚠ À nettoyer avant l'arrivée des étudiants : bash $CLEAN" >&2
else
    # La fiche porte les correctifs de la session : déplacée HORS du dépôt d'abord, sinon elle ne finirait
    # que dans l'archive. Chemins absolus — rien ne dépend du dossier courant.
    FICHES="$HOME/examen-fiches"
    if mkdir -p "$FICHES" && mv "$LAB/$FICHE" "$FICHES/"; then
        echo "  fiche déplacée hors du dépôt : $FICHES/$FICHE"
    else
        # Echec du déplacement : la fiche n'est pas perdue pour autant, elle part dans l'archive
        # (le motif lab/fiche-*.txt la couvre) — mais il faut le savoir avant de distribuer.
        echo "  ⚠ Fiche déplacée avec difficulté : vérifier qu'elle est bien dans $FICHES ou dans l'archive." >&2
    fi
    [ "$SKIP_CHECK" -eq 1 ] && echo "  ⚠ Audit sauté (--skip-check) : nettoyage d'un environnement non vérifié." >&2
    echo "  ⚠ Ce poste ne pourra plus préparer de session (ni faire 'git pull')."
    echo "    Session suivante : tar xzf ~/prof-sauvegarde-*.tar.gz -C $(dirname "$LAB")   ou re-clone depuis « examen-base »."
    echo "  ⚠ Fiche et archive restent lisibles par un compte sudo : sortez-les de la VM avant l'arrivée des étudiants."
    echo ""
    bash "$CLEAN"; exit $?
fi
