# TP1 — Fiche de renseignement ACME-BE        (nom, prénom)

> **BROUILLON pré-rempli** à partir de l'exploration locale des fichiers de la cible.
> À relire, vérifier dans le navigateur (`http://localhost:8080`) et **reformuler avec tes mots** —
> tu dois pouvoir tout expliquer à l'oral. Sections en ⬜ = à faire en séance/chez toi.

## Trouvailles

| # | Information | Source (page / fichier) | Méthode (outil, commande) | Fuite volontaire ? |
|---|---|---|---|---|
| 1 | Personnes et rôles : Jean Lefevre (CEO), Sophie Maes (resp. IT), Karim Haddad (développeur) | `equipe.html` | navigateur | **Volontaire** |
| 2 | Format des e-mails : `initiale.prenom@acme-be.example` + adresses de S. Maes et K. Haddad | `equipe.html` (« Format des adresses… ») | navigateur | Volontaire (le format est un renseignement clé pour un fraudeur) |
| 3 | Commentaire caché : ancienne sauvegarde dans `/interne-old/` (+ flag) | code source de `index.html` | `Ctrl+U` / view-source | **Fuite** |
| 4 | `robots.txt` indique `Disallow: /interne-old/` → l'archive est atteignable directement | `robots.txt` puis `/interne-old/index.html` | navigateur (robots.txt ne protège rien, il *indique*) | Fuite |
| 5 | Mémo IT : webmail et VPN = **mêmes identifiants que la session Windows** ; mot de passe admin partagé fixé par M. Vandenberghe | `/interne-old/index.html` | navigateur (via robots.txt + commentaire) | Fuite |
| 6 | Comptabilité : Nadia Peeters, `factures@acme-be.example`, **paiements traités chaque vendredi** | `contact.html` | navigateur | Volontaire — mais exactement ce qu'un fraudeur au virement cherche |
| 7 | CEO **absent du 17 au 20 novembre** (salon EuroElec, Munich), joignable uniquement par e-mail | `blog.html` | navigateur | Volontaire — fenêtre idéale pour une fraude au président |
| 8 | Siège : photo géolocalisée → **Passage de l'Ergot 34, 1348 Louvain-la-Neuve** (GPS EXIF 50.6694 N, 4.6144 E) | `files/siege.jpg` | `exiftool siege.jpg` puis géocodage inverse | Fuite |
| 9 | Auteur de la photo : **Sophie Maes**, iPhone 13, iOS 16.3.1, le 2025-03-12 08:47 | EXIF de `siege.jpg` (Artist, XPAuthor, Software, DateTime) | `exiftool` | Fuite |
| 10 | Photo réunion IT : auteur `s.maes`, logiciel « ACME PhotoCam 2.0 », 2024-11-28 ; **post-it Wi-Fi invités visible dans l'image** (SSID + mot de passe) | `files/equipe-2024.jpg` | `exiftool` + **zoom sur la photo elle-même** | Fuite (mot de passe Wi-Fi public !) |
| 11 | Procedure VPN : auteur **`m.vandenberghe`**, chemin interne `C:\Users\m.vandenberghe\Documents\acme\procedures\vpn.docx`, Word 2019, créé le 2025-03-14 | `files/procedure-vpn.docx` (`docProps/core.xml`, texte du document) | `unzip -o procedure-vpn.docx` / exiftool | Fuite (nom de compte + arborescence interne) |
| 12 | Rapport 2025 : auteur **`j.lefevre`** (= le CEO !), Word 2019 puis republié via `pypdf`, sujet « public » | `files/rapport-2025.pdf` (métadonnées) | `exiftool rapport-2025.pdf` / `pdfinfo` | Fuite — confirme le format d'e-mail du CEO : `j.lefevre@acme-be.example` |
| 13 | Pense-bête interne : autoindex de `/files/` à désactiver + jeton **base64** décodable | `files/notes.txt` | répertoire listé (autoindex) + `base64 -d` | Fuite |
| 14 | `logo.png` contient un **ZIP caché** (`secret.txt`) | `files/logo.png` | `file`, `binwalk`, `unzip` | Fuite |
| 15 | QR code = Wi-Fi invités : `WIFI:S:ACME-Guest;T:WPA;P:...;;` → le **mot de passe Wi-Fi** est publié | `files/qr.png` | `zbarimg qr.png` (ou téléphone) | Fuite |
| 16 | Portail webmail en **HTTP simple**, commentaire : « HTTPS + MFA prévus après la migration VPN, en attendant identifiants transmis en clair » | code source de `webmail.html` | `Ctrl+U` | Fuite / faille de conception |
| 17 | Personne qui travaille chez ACME mais **n'apparaît pas sur le site** : **M. Vandenberghe, administrateur système** | mémo `/interne-old/` + métadonnées du DOCX (`m.vandenberghe`) | recoupement de deux sources | Fuite — et cible n°1 (il détient le mot de passe admin partagé) |

## Flags

| Flag | Où | Comment |
|---|---|---|
| `ACME{html_source_oublie}` | commentaire dans le code source de l'accueil | `Ctrl+U` |
| `ACME{robots_cache_le_backup}` | `/interne-old/index.html` (atteint via robots.txt) | navigateur |
| `ACME{exif_garde_tout}` | champ UserComment des EXIF de `siege.jpg` | `exiftool siege.jpg` |
| `ACME{zoom_sur_la_post_it}` | **post-it dans la photo** `equipe-2024.jpg` (Wi-Fi invités) | regarder l'image, zoomer |
| `ACME{docx_chemin_interne}` | texte de `procedure-vpn.docx` (« jeton de suivi ») | ouvrir le DOCX / `unzip -p … word/document.xml` |
| `ACME{pdf_metadata_auteur}` | métadonnées Keywords de `rapport-2025.pdf` (auteur `j.lefevre`) | `exiftool rapport-2025.pdf` |
| `ACME{binwalk_zip_planque}` | ZIP imbriqué dans `logo.png` → `secret.txt` | `binwalk logo.png` puis extraire + `unzip` |
| `ACME{base64_facile_a_lire}` | jeton base64 de `files/notes.txt` | `echo 'QUNNRX…' \| base64 -d` |
| `ACME{qr_code_scanne}` | QR code `files/qr.png` (mot de passe du Wi-Fi invités) | `zbarimg qr.png` ou téléphone |
| ⬜ flag 10 — mission 6 (SET) | à récupérer en séance | clonage webmail + identifiants bidons |

## Le profil de la cible

| Question du fraudeur | Réponse | Source |
|---|---|---|
| **Qui** convaincre de faire un virement ? | Nadia Peeters (comptabilité) — elle traite les factures fournisseurs, paiements le vendredi | `contact.html` |
| Au **nom de qui** écrire ? | Jean Lefevre, CEO (autorité + urgence « salon ») | `equipe.html`, blog |
| Quelle **adresse e-mail** imiter ? (déduite) | `j.lefevre@acme-be.example` — format publié + auteur PDF `j.lefevre` le confirme | `equipe.html` + métadonnées du PDF |
| **Quand** frapper ? | Du 17 au 20 novembre (CEO à Munich, injoignable par téléphone) — idéalement un **vendredi**, jour des paiements | blog + contact |
| Quels **détails internes** pour la crédibilité ? | Migration VPN en cours ; webmail/VPN = session Windows ; chemin interne `C:\Users\m.vandenberghe\…` ; référence à l'équipe de Sophie Maes ; adresse du siège (Passage de l'Ergot) | `/interne-old/`, DOCX, EXIF |
| Par **quel portail** ? | Le webmail (`webmail.html`) — HTTP, sans MFA pour l'instant | source de `webmail.html` + mémo interne |

Maillon le plus facile à casser : **la réutilisation du même mot de passe** (Windows = webmail = VPN)
sans MFA — un seul vol de session compromet tout.

## Le phishing kit (mission 6) ⬜ (à compléter en séance)

- Ce qui trahissait la fausse page : ⬜ *(indice : la barre d'adresse — IP `127.0.0.1:port` au lieu du
  nom de domaine, pas de cadenas HTTPS ; et après validation, retour vers le vrai portail si
  `HARVESTER_REDIRECT=ON`)*
- Pourquoi le **MFA** protège : le mot de passe volé ne suffit plus à se connecter — il manque le
  second facteur. ⬜ *(avec tes mots)*
- Pourquoi un **gestionnaire de mots de passe** protège presque automatiquement : il ne remplit
  l'identifiant que sur le vrai domaine enregistré ; sur une page clonée (mauvaise URL), rien n'est
  auto-rempli. ⬜ *(avec tes mots)*

## Mission 4 — `ephec.be` (sources publiques) ⬜ (en séance, lecture seule uniquement)

Commandes prévues : `whois ephec.be`, `dig ephec.be MX +short`, `dig ephec.be TXT +short`,
crt.sh (`?q=ephec.be`), Wayback Machine, dorks `site:ephec.be filetype:pdf` / `inurl:login`.
*(Si les ports 43/53 sont filtrés par le réseau de l'école : whois DNS Belgium + mxtoolbox.com.)*

## Recommandations pour ACME (3, dont une anti-phishing)

1. **Hygiène des fichiers publiés** *(fuites de métadonnées et de chemins)* : nettoyer les photos et
   documents avant publication (`mat2 siege.jpg equipe-2024.jpg`), désactiver l'autoindex de `/files/`,
   retirer le commentaire HTML, supprimer `/interne-old/` (et purger caches/archives), remplacer le
   mot de passe Wi-Fi du post-it et du QR par un réseau invité isolé à secret fort.
2. **Côté identifiants** *(réutilisation + pas de MFA)* : un mot de passe unique par service
   (gestionnaire de mots de passe), activer **tout de suite le MFA sur webmail et VPN** au lieu
   d'attendre la migration, passer le portail en HTTPS — les identifiants circulent en clair aujourd'hui.
3. **Anti-phishing / fraude au virement** *(la parade à la mission 6)* : double validation des
   virements (contre-appel au numéro connu, pas celui donné dans l'e-mail), authentification e-mail
   (SPF/DMARC) pour rendre l'usurpation plus difficile, procédure écrite « urgence + changement de RIB
   = vérification par un autre canal », et formation du personnel comptable aux signaux (expéditeur
   `j.lefevre@…` falsifiable, moment d'absence connu).

## Une action pour moi ⬜

⬜ *(au choix, à faire vraiment : activer le MFA sur mon compte Google/messagerie, vérifier mon e-mail
sur haveibeenpwned et changer les mots de passe en fuite, arrêter de réutiliser mon pseudo partout —
`sherlock monpseudo` montre combien de comptes il relie.)*
