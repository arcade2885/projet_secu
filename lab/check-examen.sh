#!/usr/bin/env bash
# =============================================================================
# Vérification de bout en bout de l'environnement d'examen — outil PROF (et test blanc).
# À lancer APRÈS « docker compose up -d », en laissant ~90 s à MySQL/Samba.
#   cd lab && bash check-examen.sh          (utilisateur du groupe docker, sans sudo)
# Sort avec un code non nul si une vérification obligatoire échoue → prêt = exit 0.
# =============================================================================
set -u
LAB="$(cd "$(dirname "$0")" && pwd)"
cd "$LAB"

pass=0; fail=0; warn=0
ok()   { echo "  [OK] $1"; pass=$((pass+1)); }
ko()   { echo "  [!!] $1"; fail=$((fail+1)); }
avert(){ echo "  [..] $1"; warn=$((warn+1)); }

echo "== 1. Outils de la VM (tableau §2 de 01-environnement.md) =="
for c in docker nmap tshark exiftool binwalk zbarimg smbclient redis-cli mysql snmpwalk curl; do
    command -v "$c" >/dev/null && ok "outil : $c" || ko "outil manquant : $c (voir §2 de 01-environnement.md)"
done
for c in john searchsploit burpsuite; do   # bonus d'examen : absence = avertissement seulement
    command -v "$c" >/dev/null && ok "outil bonus : $c" || avert "outil bonus absent : $c (non bloquant)"
done
command -v qrencode >/dev/null && ok "outil prof : qrencode (rotation du jeton QR de la variante)" \
    || avert "qrencode absent : make_variante.sh ne pourra pas faire tourner le jeton Wi-Fi (à installer AVANT l'instantané)"

echo "== 2. Conteneurs =="
if ! docker info >/dev/null 2>&1; then
    ko "démon Docker injoignable (groupe docker actif ? VM démarrée ?) — la suite a besoin de Docker"
else
    running="$(docker compose ps --status running --services | tr '\n' ' ')"
    for s in acme-site web ssh redis silent smb db snmp juice; do
        grep -qw "$s" <<<"$running" && ok "conteneur up : $s" || ko "conteneur pas up : $s (docker compose ps / logs)"
    done
    h="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{end}}' examen-smb 2>/dev/null)"
    [ "$h" = "healthy" ] && ok "Samba healthy" || ko "Samba pas encore healthy (état : ${h:-?}) — attendre ~90 s et relancer"
fi

echo "== 3. Services HTTP de l'hôte =="
code="$(curl -s -o /tmp/_acme.html -w '%{http_code}' -m 5 http://localhost:8080/ || echo 000)"
[ "$code" = "200" ] && ok "site ACME (partie A) : HTTP 200" || ko "site ACME : HTTP $code"
grep -qi acme /tmp/_acme.html 2>/dev/null && ok "site ACME : contenu reconnu" || ko "site ACME : contenu inattendu (montage cibles/site ?)"
code="$(curl -s -o /tmp/_juice.html -w '%{http_code}' -m 10 http://localhost:3000/ || echo 000)"
[ "$code" = "200" ] && ok "Juice Shop (partie D) : HTTP 200" || ko "Juice Shop : HTTP $code"
grep -qi juice /tmp/_juice.html 2>/dev/null && ok "Juice Shop : contenu reconnu" || ko "Juice Shop : contenu inattendu"

echo "== 4. Cibles de la partie B (réseaux Docker, non publiées sur l'hôte) =="
curl -s -m 5 http://172.21.0.10/ | grep -qi '<' && ok "web httpd 172.21.0.10:80" || ko "web httpd 172.21.0.10:80 injoignable"
redis-cli -h 172.21.0.13 ping 2>/dev/null | grep -q PONG && ok "redis 172.21.0.13:6379 (PONG)" || ko "redis 172.21.0.13:6379 injoignable"
timeout 3 bash -c '</dev/tcp/172.21.0.11/22' 2>/dev/null && ok "ssh 172.21.0.11:22" || ko "ssh 172.21.0.11:22 injoignable"
timeout 3 bash -c '</dev/tcp/172.22.0.12/3306' 2>/dev/null && ok "mysql 172.22.0.12:3306" || ko "mysql 172.22.0.12:3306 injoignable (démarre en ~90 s)"
if smbclient //172.22.0.13/public -N -c 'dir' >/dev/null 2>&1 \
   || smbclient //172.22.0.13/public -U 'guest%' -c 'dir' >/dev/null 2>&1; then
    ok "smb 172.22.0.13 (partage public invité)"
else
    ko "smb 172.22.0.13 : partage public inaccessible en invité"
fi
# Le second constat de B2 repose sur la note IT laissée sur le partage public (compte applicatif RH).
smbclient //172.22.0.13/public -N -c 'dir it-migration-note.txt' >/dev/null 2>&1 \
    && ok "smb public : note IT (compte applicatif RH) lisible en invité — chaîne B2 jouable" \
    || ko "smb public : it-migration-note.txt introuvable — le constat « secret découvert » de B2 n'est plus faisable"
if smbclient //172.22.0.13/staff -N -c 'dir' >/dev/null 2>&1; then
    ko "smb staff : accessible SANS identifiant (attendu : guest ok = no) — resserrer docker-compose.yml"
else
    ok "smb staff : refusé en invité (le compte applicatif ne se lit que sur le partage public)"
fi
# Compte applicatif RH créé par cibles/db/init.sql ; le mot de passe doit rester identique à celui
# publié dans cibles/smb/public/it-migration-note.txt (les deux fichiers forment une seule source).
hr_ok="non"
for opt in "" "--ssl-verify-server-cert=0"; do
    if mysql --connect-timeout=5 $opt -h 172.22.0.12 -uhrapp -pHrApp-2024-Read7 \
         -e "select cfg_value from employees.system_config where cfg_key='backup_pw'" >/dev/null 2>&1; then
        hr_ok="oui"; [ -n "$opt" ] && avert "mysql : ~/.my.cnf absent (la variante $opt a suffi ici) — make_session.sh le pose"
        break
    fi
done
[ "$hr_ok" = "oui" ] \
    && ok "mysql : compte applicatif hrapp (lecture seule) admis depuis la VM" \
    || ko "mysql : compte hrapp refusé — init.sql non appliqué ? (docker compose down -v && docker compose up -d, mêmes paramètres)"
comm="$(basename "$(ls "$LAB"/cibles/snmp/*.snmprec 2>/dev/null | head -n1)" .snmprec)"
if [ -n "$comm" ]; then
    # OID numérique (les alias MIB type « system » sont désactivés par défaut sur Debian/Kali)
    snmpwalk -t 2 -r 1 -v2c -c "$comm" 172.22.0.14 1.3.6.1.2.1.1 >/dev/null 2>&1 && ok "snmp 172.22.0.14:161 (communauté testée : $comm)" || ko "snmp 172.22.0.14:161 injoignable avec la communauté des cibles"
else
    ko "fichier .snmprec introuvable dans cibles/snmp — impossible de tester le SNMP"
fi

echo "== 5. Mode CTF (partie D) =="
docker compose logs juice 2>&1 | grep -qi "ctf validated" && ok "Juice Shop démarré en mode CTF" || ko "mode CTF non détecté dans les logs juice (NODE_ENV=ctf ?)"
# La clé qui compte est celle de l'INSTANCE (codes vus par l'étudiant). Un shell avec une clé périmée
# afficherait des codes faux à recopier dans la copie prof → on compare et on corrige le tir.
live_key="$(docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' examen-juice 2>/dev/null \
            | sed -n 's/^EXAM_CTF_KEY=//p' | head -1)"
use_key="${EXAM_CTF_KEY:-}"
if [ -n "$live_key" ]; then
    if [ -n "$use_key" ] && [ "$use_key" != "$live_key" ]; then
        ko "clé de ce shell (${use_key:0:8}…) ≠ celle de l'instance en cours (${live_key:0:8}…) — codes affichés ci-dessous avec la clé de L'INSTANCE"
    fi
    use_key="$live_key"
fi
if [ -n "$use_key" ]; then
    EXAM_CTF_KEY="$use_key" python3 "$LAB/juice_ctf_codes.py" >/dev/null 2>&1 \
        && ok "codes de session calculables (clé de l'instance ${use_key:0:8}…) — les voici pour la copie prof :" \
        || ko "juice_ctf_codes.py a échoué (python3 dispo ?)"
    [ "$fail" -eq 0 ] && EXAM_CTF_KEY="$use_key" python3 "$LAB/juice_ctf_codes.py" | sed 's/^/       /'
else
    avert "EXAM_CTF_KEY introuvable (shell et instance) : codes non affichés (normal hors session d'examen)"
fi

echo "== 6. Captures de la partie C =="
for f in capture-arp-telnet.pcap capture-dns.pcap capture-synflood.pcap; do
    p="$LAB/captures/$f"
    if [ -s "$p" ] && tshark -r "$p" -c 1 >/dev/null 2>&1; then
        ok "capture lisible par Wireshark/tshark : $f"
    else
        ko "capture absente ou illisible : $f (relancer : python3 make_pcaps.py --seed N)"
    fi
done

echo "== 7. Dossiers de travail des étudiants (chemins cités dans le sujet) =="
# Le compte étudiant peut être un compte dédié (§6 de 01-environnement.md) : on cherche ~/examen du
# compte qui lance le script ET tout /home/*/examen, et un seul endroit correctement rempli suffit.
found_cap="" ; found_ren=""
for h in "$HOME" $(ls -d /home/* 2>/dev/null); do
    n="$(ls "$h"/examen/captures/*.pcap 2>/dev/null | wc -l)"
    [ "$n" -eq 3 ] && found_cap="$h/examen/captures ($n)"
    [ -d "$h/examen-rendu" ] && found_ren="$h/examen-rendu"
done
if [ -n "$found_cap" ]; then
    ok "~/examen/captures : les 3 captures de la session sont placées — $found_cap"
else
    n_any="$(for h in "$HOME" $(ls -d /home/* 2>/dev/null); do ls "$h"/examen/captures/*.pcap 2>/dev/null; done | wc -l)"
    if [ "$n_any" -gt 0 ]; then
        ko "~/examen/captures : $n_any capture(s) trouvée(s), mais jamais 3 au même endroit — relancer bash make_session.sh (sans changer le seed)"
    else
        avert "~/examen/captures introuvable — normal hors session ; make_session.sh le remplit avant l'arrivée des étudiants"
    fi
fi
[ -n "$found_ren" ] && ok "dossier de rendu prêt : $found_ren" \
    || avert "~/examen-rendu absent — créé par make_session.sh"
# L'aide-mémoire autorisé doit être présent sur la VM (déposé par make_session.sh) en plus du papier.
aide=""
for h in "$HOME" $(ls -d /home/* 2>/dev/null); do
    [ -f "$h/examen/04-aide-memoire-commandes.md" ] && aide="$h/examen/04-aide-memoire-commandes.md"
done
[ -n "$aide" ] && ok "aide-mémoire autorisé déposé sur la VM : $aide" \
    || avert "aide-mémoire absent du dossier ~/examen des étudiants — déposé par make_session.sh (exemplaire papier obligatoire dans ce cas)"

echo ""
echo "== Résultat : $pass vérifications OK, $fail problème(s), $warn avertissement(s) =="
if [ "$fail" -eq 0 ]; then echo "ENVIRONNEMENT PRÊT."; exit 0; else echo "Corriger les [!!] avant de lancer l'examen."; exit 1; fi
