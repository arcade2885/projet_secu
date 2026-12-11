#!/usr/bin/env bash
# =============================================================================
# make_variante.sh — fait tourner la copie du site ACME d'une session a l'autre
# (anti-recyclage partie A) et IMPRIME les nouvelles valeurs attendues : la copie
# prof n'a plus rien a recopier a la main, elle recopie ce que le script affiche.
#
#   cd lab && bash make_variante.sh                 # variante aleatoire + restart + fiche
#   bash make_variante.sh --variant 3               # variante deterministe N (rejouable)
#   bash make_variante.sh --variant 3 --seed 30483  # + check-corrige.sh verifie apres
#   bash make_variante.sh --reset                   # revient au site d'origine (dépôt)
#   bash make_variante.sh --no-restart              # ne redemarre pas acme-site
#
# Ce qui change : salon (nom, ville, dates), jour de paiement, nom du comptable,
# nom du CEO (donc l'adresse a impersonifier), et les 4 jetons ACME{...}.
# Ce qui NE change PAS ici : les reponses PCAP (seed) et les codes CTF (cle).
# =============================================================================
set -euo pipefail
LAB="$(cd "$(dirname "$0")" && pwd)"
cd "$LAB"

SITE="cibles/site" ; MIRROR="$LAB/.site-orig" ; URL="http://localhost:8080"
VARIANT="" ; SEED="" ; RESET=0 ; DO_RESTART=1 ; QR=1
usage() { echo "Usage : bash make_variante.sh [--variant N] [--seed N] [--reset] [--no-restart] [--no-qr]" >&2; }

while [ $# -gt 0 ]; do
    case "$1" in
        --variant)    VARIANT="$2"; shift 2 ;;
        --seed)       SEED="$2"; shift 2 ;;
        --reset)      RESET=1; shift ;;
        --no-restart) DO_RESTART=0; shift ;;
        --no-qr)      QR=0; shift ;;
        -h|--help)    usage; exit 0 ;;
        *) usage; exit 2 ;;
    esac
done

# --- Pools de valeurs fictives (sans accents : les jetons et e-mails en dependent) ----
# Tailles differentes (5/6/5/8) => lcm = 120 combinaisons avant repetition.
CEOS=("Jean Lefevre" "Marc Dubois" "Peter Janssens" "Yvan Moreau" "Karin Peeters")
COMPTA=("Nadia Peeters" "Marta Lopes" "Eric Vermeulen" "Sonia Wouters" "Paul Dujardin" "Ines Claes")
JOURS=("vendredi" "mardi" "jeudi" "mercredi" "lundi")
# salon|ville|periode (insere tel quel dans « au salon X a <ville> <periode> »)
SALONS=("EuroElec|Munich|du 17 au 20 novembre"
        "TechDays|Anvers|du 9 au 12 fevrier"
        "ConnectWorld|Bruxelles|du 2 au 5 decembre"
        "Industrie et IT|Lyon|du 21 au 24 janvier"
        "Electronix|Utrecht|du 13 au 16 mars"
        "SmartFactory|Gand|du 8 au 11 septembre"
        "CyberWeek|Nantes|du 20 au 23 octobre"
        "MediTronics|Eindhoven|du 4 au 7 mai")

# --- Restauration de la base saine (dépôt si git, sinon miroir .site-orig) -----------
restore() {
    if git -C "$LAB" rev-parse --git-dir >/dev/null 2>&1; then
        git -C "$LAB" checkout -- "$SITE" && echo "site restaure depuis le depot (git)"
    elif [ -d "$MIRROR" ]; then
        rm -rf "$SITE" && cp -a "$MIRROR" "$SITE" && echo "site restaure depuis $MIRROR"
    else
        echo "NI depot git NI miroir : impossible de restaurer le site d'origine." >&2
        exit 1
    fi
}

# Premier lancement sans git : on garde un miroir intact du site avant toute edition.
if ! git -C "$LAB" rev-parse --git-dir >/dev/null 2>&1 && [ ! -d "$MIRROR" ]; then
    cp -a "$SITE" "$MIRROR" && echo "miroir du site d'origine cree : $MIRROR"
fi

restore
if [ "$RESET" -eq 1 ]; then
    if [ "$DO_RESTART" -eq 1 ] && docker ps --format '{{.Names}}' | grep -qx examen-acme-site; then
        docker compose restart acme-site >/dev/null && echo "acme-site relance sur le site d'origine."
    fi
    exit 0
fi

[ -n "$VARIANT" ] || VARIANT="$(( RANDOM % 97 + 1 ))"
i=$(( (VARIANT - 1) % ${#CEOS[@]} )) ; j=$(( (VARIANT * 5 + 1) % ${#COMPTA[@]} ))
k=$(( (VARIANT * 2) % ${#JOURS[@]} )) ; l=$(( (VARIANT * 5 + 2) % ${#SALONS[@]} ))
CEO="${CEOS[$i]}" ; COMPTABLE="${COMPTA[$j]}" ; JOUR="${JOURS[$k]}"
IFS='|' read -r SALON VILLE PERIODE <<<"${SALONS[$l]}"
T1="v${VARIANT}_source_html" ; T2="v${VARIANT}_base64_notes"
T3="v${VARIANT}_qr_wifi"     ; T4="v${VARIANT}_backup_cache"

echo "=== Variante $VARIANT : CEO=$CEO · comptable=$COMPTABLE · paiement=$JOUR · salon=$SALON ($VILLE, $PERIODE) ==="

# --- Application des variantes (le site est revenu a la base saine juste avant) ------
sed -i "s|ACME au salon EuroElec 2026|ACME au salon ${SALON} 2026|"              "$SITE/blog.html"
sed -i "s|EuroElec de Munich du 17 au 20 novembre|${SALON}, a ${VILLE}, ${PERIODE}|" "$SITE/blog.html"
sed -i "s|Notre CEO Jean Lefevre |Notre CEO ${CEO} |"                             "$SITE/blog.html"
sed -i "s|<li>Jean Lefevre - CEO</li>|<li>${CEO} - CEO</li>|"                     "$SITE/equipe.html"
sed -i "s|(Nadia Peeters)|(${COMPTABLE})|"                                        "$SITE/contact.html"
sed -i "s|Paiements traites chaque vendredi\.|Paiements traites chaque ${JOUR}.|" "$SITE/contact.html"
sed -i "s|ACME{html_source_oublie}|ACME{${T1}}|"                                 "$SITE/index.html"
sed -i "s|ACME{robots_cache_le_backup}|ACME{${T4}}|"                              "$SITE/interne-old/index.html"
B64="$(printf 'ACME{%s}' "$T2" | base64 -w0)"
sed -i "s|QUNNRXtiYXNlNjRfZmFjaWxlX2FfbGlyZX0=|${B64}|"                           "$SITE/files/notes.txt"

QR_MSG="QR non regenere (--no-qr)"
if [ "$QR" -eq 1 ] && command -v qrencode >/dev/null 2>&1; then
    qrencode -o "$SITE/files/qr.png" -s 8 "WIFI:S:ACME-Guest;T:WPA;P:ACME{${T3}};;" \
        && QR_MSG="QR Wi-Fi regenere (jeton ACME{${T3}})"
elif [ "$QR" -eq 1 ]; then
    QR_MSG="QR NON regenere : installer qrencode (sudo apt install qrencode) pour varier aussi ce jeton"
fi

# --- Redemarrage du serveur et controle que le site servi porte bien la variante -----
if [ "$DO_RESTART" -eq 1 ]; then
    if docker ps --format '{{.Names}}' | grep -qx examen-acme-site; then
        docker compose restart acme-site >/dev/null
        for _ in $(seq 1 20); do
            [ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 "$URL/" || echo 000)" = "200" ] && break
            sleep 1
        done
    else
        echo "(acme-site pas lance : redemarrez l'environnement avant de verifier)" >&2
    fi
fi

# --- Le site est-il servi ? (sinon les valeurs affichees viennent des calculs) -------
SITE_UP=0
[ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 "$URL/" || echo 000)" = "200" ] && SITE_UP=1
if [ "$SITE_UP" -eq 0 ]; then
    echo "(acme-site pas joignable sur $URL : valeurs calculees, non relues sur le site servi)" >&2
fi

# --- Valeurs attendues, relues SUR LE SITE SERVI (et pas dans les fichiers) ----------
# `page` renvoie toujours 0 : sans ça, pipefail + un curl en echec interrompraient le script.
page() { curl -s -m 5 "$URL$1" 2>/dev/null || true; }
ceo_s="$(page /equipe.html | sed -n 's|.*<li>\(.*\) - CEO</li>.*|\1|p' | head -1)"
compta_s="$(page /contact.html | sed -n 's|.*service comptabilite (\([^)]*\)).*|\1|p' | head -1)"
jour_s="$(page /contact.html | sed -n 's|.*Paiements traites chaque \([a-z]*\)\..*|\1|p' | head -1)"
salon_s="$(page /blog.html | sed -n 's|.*<h3>ACME au salon \([^<]*\)</h3>.*|\1|p' | head -1)"
absence_s="$(page /blog.html | sed -n 's|.*au salon \(.*\)\. Il sera.*|\1|p' | head -1)"
tok_src="$(page / | grep -oE 'ACME\{[a-z0-9_]+\}' | head -1 || true)"
tok_old="$(page /interne-old/ | grep -oE 'ACME\{[a-z0-9_]+\}' | head -1 || true)"
tok_b64="$(page /files/notes.txt | grep -oE '[A-Za-z0-9+/]{16,}={0,2}' | head -1 | base64 -d 2>/dev/null || true)"

# Filets de securite : valeurs calculees si la relecture n'a rien donne.
# NB : ne PAS ecrire ${tok:-ACME{y}} — l'accolade du defaut ferme l'expansion et laisse un « } »
# litteral a la fin (le correctif prof afficherait alors ACME{jeton}} , different du site).
CEO="${ceo_s:-$CEO}" ; COMPTABLE="${compta_s:-$COMPTABLE}" ; JOUR="${jour_s:-$JOUR}"
SALON_TITRE="${salon_s:-$SALON 2026}" ; ABSENCE="${absence_s:-$SALON, a $VILLE, $PERIODE}"
[ -n "$tok_src" ] || tok_src="ACME{$T1}"
[ -n "$tok_old" ] || tok_old="ACME{$T4}"
[ -n "$tok_b64" ] || tok_b64="ACME{$T2}"
TOK_SRC="$tok_src" ; TOK_OLD="$tok_old" ; TOK_B64="$tok_b64"
for t in "$TOK_SRC" "$TOK_OLD" "$TOK_B64"; do          # un jeton mal forme = copie prof fausse
    grep -qE '^ACME\{[A-Za-z0-9_]+\}$' <<<"$t" || echo "ATTENTION : jeton de forme inattendue -> $t" >&2
done
lc="$(tr '[:upper:]' '[:lower:]' <<<"$CEO")" ; pre="${lc%% *}" ; nom="${lc##* }"
login="${pre:0:1}.${nom}@acme-be.example"

FICHE="fiche-variance-${VARIANT}-$(date +%Y%m%d-%H%M%S).txt"   # seconde + variante : pas d'ecrasement entre deux groupes
{
    echo "==== VARIANTE $VARIANT DU SITE ACME — $(date '+%Y-%m-%d %H:%M') — NE PAS DIFFUSER ===="
    echo "(a recopier dans la copie prof, partie A ; re-appliquer a l'identique :"
    echo " bash make_variante.sh --variant $VARIANT)"
    if [ "$SITE_UP" -eq 1 ]; then
        echo "(valeurs relues sur le site servi par acme-site)"
    else
        echo "(ATTENTION : acme-site n'etait pas joignable — valeurs calculees, a relire apres restart)"
    fi
    echo ""
    echo "--- Reponse A2 (profil de la cible) ---"
    echo "  Cible                  : $COMPTABLE (comptabilite, ordres du $JOUR)"
    echo "  E-mail a impersonifier : $login   (regle publiee dans equipe.html : premiere lettre du prenom + nom)"
    echo "  Fenetre d'absence      : $SALON_TITRE — $ABSENCE"
    echo "  Argument temporel      : frapper un $JOUR (jour des paiements), pendant l'absence annoncee"
    echo ""
    echo "--- Jetons ACME{...} de cette variante ---"
    echo "  A1 code source index.html : $TOK_SRC"
    echo "  A3 base64 de files/notes.txt : $TOK_B64"
    echo "  A2/A4 archive /interne-old/ : $TOK_OLD"
    echo "  QR Wi-Fi (files/qr.png) : ${QR_MSG}"
    if [ "$QR" -eq 1 ] && command -v qrencode >/dev/null 2>&1; then
        echo "     -> attendu a l'ecran zbarimg : ACME{${T3}}"
    fi
    echo ""
    echo "--- Inchange par ce script ---"
    echo "  Partie C : reponses PCAP = seed de la fiche session (make_session.sh --seed N)"
    echo "  Partie D : codes CTF = EXAM_CTF_KEY de la session (juice_ctf_codes.py)"
} > "$FICHE"

cat "$FICHE"
chmod 600 "$FICHE"   # correctif de session : seul le prof doit pouvoir la lire
echo ""
echo "Fiche ecrite dans : $LAB/$FICHE"
echo "RAPPEL : deplacer cette fiche HORS de la VM des etudiants avant de distribuer le sujet"
echo "         (elle contient les reponses de la partie A). Le site, lui, reste en variante."
echo "Pour revenir au site d'origine : bash make_variante.sh --reset"

# --- Verification croisee (le corrigé doit rester conforme a la variante) ------------
if [ -n "$SEED" ]; then
    echo ""
    echo "=== Verification croisee : check-corrige.sh --seed $SEED ==="
    if out="$(bash check-corrige.sh --seed "$SEED")"; then
        tail -n 3 <<<"$out"
    else
        grep -E '^\s+\[!!\]|^== Résultat|divergent' <<<"$out" || true
        echo "La variante a casse une reponse attendue — voir ci-dessus (et : bash make_variante.sh --reset)." >&2
    fi
fi
