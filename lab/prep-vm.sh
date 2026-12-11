#!/usr/bin/env bash
# Préparation de la VM d'examen — Kali standard, à lancer UNE FOIS par le prof,
# avec Internet, AVANT de prendre le snapshot « examen-base ».
#
# Prérequis : le dépôt complet `sécu` doit être dans la VM — le plus simple est un
# `git clone` direct dans Kali, fait MAINTENANT (la VM a encore Internet à ce stade ;
# le pare-feu examen n'existe pas encore). Exemple :
#   git clone <url-du-dépôt> ~/projet   # doit contenir project_examen/ ET secu_tp/ (le compose
#   du labo référence les cibles en ../../secu_tp/, relatif au dépôt — le nom de la racine importe peu)
# (le compose du labo référence les cibles validées en ../../secu_tp/...)
#
# Après ce script : vérifier les 4 parties, PUIS faire le snapshot (VirtualBox :
# Machine → Prendre un instantané). Chaque session d'examen repart de ce snapshot.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/../.." && pwd)"   # racine du dossier `sécu` copié dans la VM
LAB="$REPO/project_examen/lab"

echo "=== 1/5 Paquets (Kali les a presque tous déjà ; apt saute les présents) ==="
sudo apt update
# docker.io + paquets hors kali-linux-default → voir tableau §2 de 01-environnement.md
sudo apt install -y docker.io redis-tools smbclient default-mysql-client \
    snmp binwalk zbar-tools python3-scapy

echo "=== 2/5 Docker pour l'utilisateur courant (compte PROF uniquement) ==="
sudo usermod -aG docker "$USER"
echo "-> Relance la session (ou newgrp docker) avant de continuer si c'est la 1re fois."

echo "=== 3/5 Images de l'examen (~2,4 Go, à tirer maintenant qu'Internet existe) ==="
( cd "$LAB" && docker compose build --pull && docker compose pull )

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
