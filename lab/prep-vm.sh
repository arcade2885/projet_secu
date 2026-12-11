#!/usr/bin/env bash
# Préparation de la VM d'examen — Kali standard, à lancer UNE FOIS par le prof,
# avec Internet, AVANT de prendre le snapshot « examen-base ».
#
# Le dépôt est autonome (les cibles TP sont embarquées dans lab/cibles) :
#   git clone <url-du-dépôt> ~/projet_secu && cd ~/projet_secu/lab && bash prep-vm.sh
#
# Après ce script : vérifier les 4 parties, PUIS faire le snapshot (VirtualBox :
# Machine → Prendre un instantané). Chaque session d'examen repart de ce snapshot.
set -euo pipefail

LAB="$(cd "$(dirname "$0")" && pwd)"   # le dossier contenant ce script (lab/)

if [ ! -f "$LAB/docker-compose.yml" ] || [ ! -d "$LAB/cibles" ]; then
    echo "ERREUR : prep-vm.sh doit rester dans le dossier lab/ du dépôt (docker-compose.yml et cibles/ attendus à côté)." >&2
    exit 1
fi

echo "=== 1/5 Paquets (Kali les a presque tous déjà ; apt saute les présents) ==="
sudo apt update
# docker.io + paquets hors kali-linux-default → voir tableau §2 de 01-environnement.md
# NB : le plugin `docker compose` n'existe PAS en paquet dans les dépôts Kali (vérifié sur
# pkg.kali.org) → installé en binaire officiel, méthode indépendante de la distribution.
sudo apt install -y docker.io redis-tools smbclient default-mysql-client \
    snmp binwalk zbar-tools python3-scapy qrencode
# qrencode sert au prof uniquement : make_variante.sh regenere files/qr.png avec un jeton Wi-Fi different

if ! docker compose version >/dev/null 2>&1; then
    echo "--- Plugin 'docker compose' absent → installation du binaire officiel Docker ---"
    ARCH="$(uname -m)"; case "$ARCH" in x86_64) ARCH=docker-compose-linux-x86_64;; aarch64) ARCH=docker-compose-linux-aarch64;; *) echo "Architecture $ARCH non gérée — installer le plugin à la main." >&2; exit 1;; esac
    sudo mkdir -p /usr/local/lib/docker/cli-plugins
    sudo curl -fL --retry 3 --progress-bar "https://github.com/docker/compose/releases/latest/download/$ARCH" \
        -o /usr/local/lib/docker/cli-plugins/docker-compose
    sudo chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
fi
docker compose version   # échoue fort si le plugin n'est toujours pas là

echo "=== 2/5 Docker pour l'utilisateur courant (compte PROF uniquement) ==="
sudo usermod -aG docker "$USER"
echo "-> Relance la session (ou newgrp docker) avant de continuer si c'est la 1re fois."

# Client MySQL : le serveur du labo présente un certificat auto-signé ; le client MariaDB de Kali
# vérifie cette chaîne par défaut et refuse la connexion (ERROR 2026). Sans ce fichier, la partie B
# est injoignable depuis la VM. make_session.sh le repose à chaque session (idempotent).
if ! grep -q 'ssl-verify-server-cert' "$HOME/.my.cnf" 2>/dev/null; then
    cp "$LAB/conf/my.cnf" "$HOME/.my.cnf" && echo "client MySQL configuré : $HOME/.my.cnf"
fi

echo "=== 3/5 Images de l'examen (~2,4 Go, à tirer maintenant qu'Internet existe) ==="
# Le compose exige EXAM_CTF_KEY (garde-fou pour le jour de l'examen). Pour un simple pull/build,
# une valeur factice suffit : les variables d'environnement ne sont PAS embarquées dans les
# images — la vraie clé de session se définit au moment du `docker compose up` (voir §sessions).
# NB : on liste les services explicitement — `ssh` et `smb` se construisent depuis ./cibles
# (aucune image correspondante sur un registre ; un `pull` global échouerait sur eux).
( cd "$LAB" && EXAM_CTF_KEY="prep-pull-only" docker compose build --pull ssh smb \
    && EXAM_CTF_KEY="prep-pull-only" docker compose pull acme-site web redis silent db snmp juice )

echo "=== 4/5 Captures de la partie C (seed par défaut ; re-générer par session) ==="
python3 "$LAB/make_pcaps.py"

echo "=== 5/5 Base exploit-db hors ligne (bonus partie B) ==="
searchsploit -u || true   # peut échouer hors du réseau du cours : sans gravité

cat <<'EOF'

Préparation terminée. CHECKLIST AVANT SNAPSHOT :
  [ ] docker compose ps            -> tout Up (MySQL/Samba ~90 s au 1er démarrage)
  [ ] navigateur : http://localhost:8080 et http://localhost:3000 répondent
  [ ] les 4 parties du sujet sont faisables sur cette VM
  [ ] PAS de snapshot avec des réponses d'étudiants ou un EXAM_CTF_KEY gravé dedans

Puis, AVANT CHAQUE session (depuis le snapshot « examen-base ») :
  export EXAM_CTF_KEY="$(openssl rand -hex 16)"   # clé CTF de la session
  python3 lab/make_pcaps.py --seed <N>            # PCAP de la session
  python3 lab/juice_ctf_codes.py                  # codes -> recopier dans la copie prof
  (éditer la copie du site ACME : dates, noms, jetons ACME{...})

Et pour le confinement réseau : voir §3 de 01-environnement.md — le plus simple est
de NE PAS brancher d'adaptateur Internet sur la VM pendant l'examen (le labo tourne
en boucle locale), les règles iptables servant de ceinture + bretelles.
EOF
