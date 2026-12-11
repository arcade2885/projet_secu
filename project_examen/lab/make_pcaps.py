#!/usr/bin/env python3
"""Génère les 3 captures PCAP de la partie C de l'examen.

Usage (une fois par le prof, AVANT le confinement réseau) :
    sudo apt install -y python3-scapy     # une seule fois
    python3 make_pcaps.py [--seed N]      # -> ./captures/*.pcap  (seed par défaut = 42)

Le seed change les identifiants volés (C1), le TTL et l'IP du cache DNS (C2) et les
sources du flood (C3). Lance `python3 make_pcaps.py --print-answers` pour imprimer le
corrigé correspondant au seed utilisé, et recopie-le dans la copie prof.

Topologie fixe des captures (documentée dans solution/corrige.md) :
    10.9.0.1 passerelle | 10.9.0.2 attaquant | 10.9.0.3 victime/utilisateur
    10.9.0.4 serveur (telnet + web:80) | 10.9.0.5 DNS local
"""
import argparse
import os
import random

from scapy.all import ARP, DNS, DNSQR, DNSRR, Ether, IP, TCP, UDP, Raw, wrpcap

GW, ATTACKER, VICTIM, SERVER, DNS_SRV = (
    "10.9.0.1", "10.9.0.2", "10.9.0.3", "10.9.0.4", "10.9.0.5"
)
MAC_GW, MAC_ATT = "aa:bb:cc:dd:ee:01", "de:ad:be:ef:00:02"
MAC_VIC, MAC_SRV, MAC_DNS = "00:11:22:33:44:03", "00:11:22:33:44:04", "00:11:22:33:44:05"
BROADCAST = "ff:ff:ff:ff:ff:ff"

CREDS_POOL = [
    ("alice", "S3cr3t-2026!"), ("jdoe", "Summer2024!"), ("npeeters", "Acme-Virement7"),
    ("k.haddad", "K@rim2025"), ("s.maes", "Louvain-la-Neuve1!"),
]
FAKE_NAMES = ["www.example.net", "www.acme-pay.be", "intranet.acme-be.example"]


def ts(pkts, t0=1_731_400_000.0):
    """Horodate des paquets de façon croissante (1 s entre chaque paquet)."""
    for i, p in enumerate(pkts):
        p.time = t0 + i * 1.0
    return pkts


def pcap_arp_telnet(rng):
    user, pw = CREDS_POOL[rng.randrange(len(CREDS_POOL))]
    pkts = []
    # 1-2 : échange ARP normal — la victime apprend la VRAIE MAC de la passerelle
    pkts.append(Ether(src=MAC_VIC, dst=BROADCAST) /
                ARP(op="who-has", psrc=VICTIM, pdst=GW))
    pkts.append(Ether(src=MAC_GW, dst=MAC_VIC) /
                ARP(op="is-at", hwsrc=MAC_GW, psrc=GW, hwdst=MAC_VIC, pdst=VICTIM))
    # 3-4 : empoisonnement — replies non sollicitées (gratuitous ARP) de l'attaquant
    for _ in range(2):
        pkts.append(Ether(src=MAC_ATT, dst=BROADCAST) /
                    ARP(op="is-at", hwsrc=MAC_ATT, psrc=GW, hwdst=BROADCAST, pdst=GW))
    # 5+ : session Telnet victime -> serveur, mais les trames partent vers l'attaquant (MITM)
    cport = 41330
    telnet = [
        ("C", TCP(flags="S", seq=1000)),                                  # SYN
        ("S", TCP(flags="SA", seq=5000, ack=1001)),                       # SYN-ACK
        ("C", TCP(flags="A", seq=1001, ack=5001)),                        # ACK
        ("S", Raw(b"ACME Telnet Server\r\nlogin: ")),                     # bannière
        ("C", Raw(f"USER {user}\r\n".encode())),                          # identifiant volé
        ("S", Raw(b"Password: ")),
        ("C", Raw(f"PASS {pw}\r\n".encode())),                            # mot de passe volé
        ("S", Raw(b"Login OK\r\n")),
    ]
    seq_c, seq_s = 1001, 5001
    for side, layer in telnet:
        is_raw = isinstance(layer, Raw)
        if side == "C":
            tcp = TCP(sport=cport, dport=23, flags="PA" if is_raw else "A",
                      seq=seq_c, ack=seq_s)
            if is_raw:
                seq_c += len(layer.load)
            pkts.append(Ether(src=MAC_VIC, dst=MAC_ATT) /  # <- la preuve du MITM : trame envoyée à l'attaquant
                        IP(src=VICTIM, dst=SERVER) / tcp / (layer if is_raw else b""))
        else:
            tcp = TCP(sport=23, dport=cport, flags="PA" if is_raw else "A",
                      seq=seq_s, ack=seq_c)
            if is_raw:
                seq_s += len(layer.load)
            pkts.append(Ether(src=MAC_ATT, dst=MAC_VIC) /  # l'attaquant relaie vers la victime
                        IP(src=SERVER, dst=VICTIM) / tcp / (layer if is_raw else b""))
    return ts(pkts), {"identifiant": user, "mot_de_passe": pw}


def pcap_dns(rng):
    name = FAKE_NAMES[rng.randrange(len(FAKE_NAMES))]
    ttl = rng.choice([86400, 3600, 604800])
    qid = 0x1337
    cport = 53531
    real_ip = "203.0.113.10"          # la VRAIE adresse (réponse légitime initiale)

    def query():
        return Ether(src=MAC_VIC, dst=MAC_DNS) / IP(src=VICTIM, dst=DNS_SRV) / \
            UDP(sport=cport, dport=53) / DNS(id=qid, rd=1, qd=DNSQR(qname=name))

    pkts = [
        # 1-2 : requête légitime + réponse correcte (TTL court) — référence saine
        query(),
        Ether(src=MAC_DNS, dst=MAC_VIC) / IP(src=DNS_SRV, dst=VICTIM) /
        UDP(sport=53, dport=cport) /
        DNS(id=qid, qr=1, rd=1, ra=1, qd=DNSQR(qname=name),
            an=DNSRR(rrname=name, type="A", ttl=300, rdata=real_ip)),
        # 3 : requête suivante — le cache du serveur local a été empoisonné entre-temps
        query(),
        # 4 : réponse empoisonnée : answer fausse + TTL anormalement long + faux NS + glue
        Ether(src=MAC_DNS, dst=MAC_VIC) / IP(src=DNS_SRV, dst=VICTIM) /
        UDP(sport=53, dport=cport) /
        DNS(id=qid, qr=1, rd=1, ra=1, aa=0, qd=DNSQR(qname=name),
            an=DNSRR(rrname=name, type="A", ttl=ttl, rdata=ATTACKER),
            ns=DNSRR(rrname=name.split(".", 1)[1], type="NS", ttl=ttl, rdata="ns.attacker.example"),
            ar=DNSRR(rrname="ns.attacker.example", type="A", ttl=ttl, rdata=ATTACKER)),
    ]
    return ts(pkts), {"nom_vise": name, "vraie_ip": real_ip,
                      "ip_fausse": ATTACKER, "ttl_injecte": ttl}


def pcap_synflood(rng):
    n_syn = 400
    pkts = []
    # Flood : n SYNs vers le port 80 du serveur, sources usurpées (203.0.113.0/24 aléatoire)
    for i in range(n_syn):
        src = f"203.0.113.{rng.randrange(1, 255)}"
        sport = rng.randrange(1024, 65535)
        pkts.append(Ether(src="ff:ee:dd:cc:bb:" + f"{i % 256:02x}", dst=MAC_SRV) /
                    IP(src=src, dst=SERVER) /
                    TCP(sport=sport, dport=80, flags="S", seq=rng.randrange(1 << 30)))
    # Le serveur répond SYN-ACK (file de demi-connexions qui se remplit... aucun ACK ne viendra)
    for i in range(60):
        pkts.append(Ether(src=MAC_SRV, dst=BROADCAST) / IP(src=SERVER, dst=f"203.0.113.{i + 1}") /
                    TCP(sport=80, dport=40000 + i, flags="SA", seq=7000 + i, ack=1))
    # Client légitime : SYN, SYN-ACK, puis deux SYN réémis sans réponse (file pleine) -> échec
    for j, flags in enumerate(["S", "SA", "S", "S"]):
        if flags == "SA":
            pkts.append(Ether(src=MAC_SRV, dst=MAC_VIC) / IP(src=SERVER, dst=VICTIM) /
                        TCP(sport=80, dport=42222, flags="SA", seq=9000, ack=2001))
        else:
            pkts.append(Ether(src=MAC_VIC, dst=MAC_SRV) / IP(src=VICTIM, dst=SERVER) /
                        TCP(sport=42222, dport=80, flags="S", seq=2001 + j))
    return ts(pkts), {"nb_syn_sans_ack": n_syn}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--print-answers", action="store_true",
                    help="imprime le corrigé du seed utilisé (à recopier dans la copie prof)")
    args = ap.parse_args()

    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "captures")
    os.makedirs(out, exist_ok=True)

    answers = {}
    for fname, fn in [("capture-arp-telnet.pcap", pcap_arp_telnet),
                      ("capture-dns.pcap", pcap_dns),
                      ("capture-synflood.pcap", pcap_synflood)]:
        rng = random.Random(args.seed)          # flux indépendant par capture => reproductible
        pkts, key = fn(rng)
        wrpcap(os.path.join(out, fname), pkts)
        answers[fname] = key
        print(f"écrit {os.path.join('captures', fname)} ({len(pkts)} paquets)")

    if args.print_answers:
        import json
        print("\n=== CORRIGÉ (seed %d) — à recopier dans la copie prof ===" % args.seed)
        print(json.dumps(answers, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
