Blindspot – guida alla pubblicazione
Costi e regole verificati a dicembre 2026. Cambiano spesso: ricontrollali sui
siti ufficiali prima di pagare o inviare qualcosa.
0. Il piano in breve
GitHub custodisce il codice. Ogni volta che lo aggiorni, il sito si
ricompila da solo (GitHub Pages) e, quando crei una "versione", si
generano i file scaricabili per Android, Windows, Mac e Linux.
Il sito è su GitHub Pages: gratis, con HTTPS. Contiene una pagina di
download e l'app web. Replit non serve (vedi punto 2).
Download: web subito, desktop e APK da GitHub, poi gli store.
1. GitHub
Prepara il progetto
Copia in C:\dev\blindspot: la cartella `.github` (con `workflows`), la
cartella `sito`, e i file `README.md`.
(Se Esplora file non mostra `.github`, è normale: le cartelle che iniziano
con il punto si vedono in VS Code.)
Aggiungi in fondo al file `.gitignore` le righe di `gitignore_aggiunte.txt`.
Controlla che esista `lib/firebase_options.dart` VERO (creato da
`flutterfire configure`). Le chiavi dentro non sono segrete: la protezione
sono le regole di Firestore. Per sicurezza, in Google Cloud Console →
API e servizi → Credenziali, limita la chiave del browser ai tuoi domini.
Decidi la licenza del codice (MIT, GPL, o tutti i diritti riservati) e
scrivila in `README.md`. Un repository pubblico senza licenza non è
riutilizzabile da altri. Controlla anche i termini d'uso dello strumento
con cui hai creato il logo, se pensi a un uso commerciale.
Carica il codice
Il modo più facile: in VS Code apri Controllo del codice sorgente (icona
del ramo) → Pubblica in GitHub → scegli repository pubblico → seleziona
tutti i file. VS Code ti fa accedere a GitHub dal browser.
Oppure da terminale (serve Git per Windows):
    cd C:\dev\blindspot
    git init
    git branch -M main
    git add .
    git commit -m "Prima versione di Blindspot"
    git remote add origin https://github.com/TUONOME/blindspot.git
    git push -u origin main

Nota: con il piano gratuito GitHub Pages richiede in genere un repository
pubblico. Questo significa che anche il codice è pubblico: va bene, ma non
metterci mai password o chiavi di firma.
Attiva il sito
Su GitHub: Settings → Pages → Build and deployment → Source: GitHub Actions.
Poi scheda Actions: vedrai partire "Pubblica sito e app web". Dopo qualche
minuto il sito è su `https://TUONOME.github.io/blindspot/`.
Poi in Firebase → Authentication → Impostazioni → Domini autorizzati
aggiungi `TUONOME.github.io`, altrimenti il login con Google e Meta non
funziona sul sito.
Aggiornare
Ogni modifica caricata su `main` aggiorna sito e app web da sola.
Creare le versioni scaricabili
Cambia `version:` in `pubspec.yaml` (es. `1.0.0+1`), carica le modifiche e:
    git tag v1.0.0
    git push origin v1.0.0

Nella scheda Actions parte "Crea le versioni scaricabili". Alla fine, in
Releases trovi `Blindspot-android.apk`, `Blindspot-windows.zip`,
`Blindspot-macos.zip` e `Blindspot-linux.tar.gz`. I link nella pagina di
download puntano sempre all'ultima versione. Se GitHub segnala che qualche
"action" è vecchia, aggiorna il numero di versione nei file `.yml`.
2. Il sito: GitHub Pages, non Replit
GitHub Pages: gratis, HTTPS, si aggiorna da solo dal codice. Consigliato.
Replit: dalla documentazione, da novembre 2026 il piano gratuito Starter
non è più disponibile ai nuovi utenti (c'è una prova di 3 giorni del piano
Core). L'hosting di siti statici costa 0 più 0,05 $ per GB di traffico, con
100 GiB inclusi nel Core. Si può usare, ma per un sito statico come il
nostro non porta vantaggi e aggiunge un servizio da gestire.
Dominio tuo (es. blindspot.it): Settings → Pages → Custom domain, poi
un record CNAME dal tuo provider. Con dominio personale, nel file
`web.yml` non cambia nulla se il repository si chiama `TUONOME.github.io`;
altrimenti, per servire l'app dalla radice, usa `--base-href "/app/"`.
Intestazioni di sicurezza (vedi SICUREZZA.md): GitHub Pages non permette
di impostarle. Se le vuoi, ospita il sito su Cloudflare Pages o Firebase
Hosting (entrambi gratuiti) al posto di GitHub Pages.
3. Rendere l'app scaricabile ovunque
Dove	Come	Costo	Note
Web e telefoni	Pagina `app/` del sito, installabile come app (PWA)	0	Funziona subito. Su Safari/iPhone alcune funzioni vocali sono limitate
Windows	`Blindspot-windows.zip` da GitHub	0	Windows mostra un avviso perché il file non è firmato. Poi Microsoft Store
Microsoft Store	Pacchetto MSIX	0 per sviluppatori individuali	Registrazione gratuita; il pacchetto lo firma lo Store
Android	`Blindspot-android.apk` da GitHub	0	Per installarlo l'utente consente le "origini sconosciute". Vedi avviso sotto
Google Play	Pacchetto `.aab` (`flutter build appbundle`)	25 $ una tantum	Account personale nuovo: test chiuso con 12 persone per 14 giorni prima di andare in produzione
iPhone e iPad	TestFlight, poi App Store	99 $ all'anno	Serve un Mac con Xcode (o un servizio di build su macOS)
Mac	`Blindspot-macos.zip`	0	Non firmato: al primo avvio tasto destro → Apri. Per evitare l'avviso serve l'account Apple
Linux	`Blindspot-linux.tar.gz`	0	Gli account Firebase non funzionano su Linux: resta in locale
Avviso Android. Google sta introducendo la verifica degli sviluppatori
anche per le app installate fuori da Google Play: obbligatoria dal 30
settembre 2026 in Brasile, Indonesia, Singapore e Thailandia e poi, secondo il
calendario, nel resto del mondo dal 2027. Esiste un account più leggero per
hobbisti. Quindi l'APK su GitHub va bene ora, ma conviene aprire presto un
account Google Play Console (25 $): serve per Play e vale anche per la
verifica.
Firma Android. Per gli aggiornamenti l'APK deve essere sempre firmato con
la stessa chiave. Crea una chiave una volta sola (`keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`), conservala in un posto sicuro (se la perdi, non puoi più
aggiornare l'app su Play), e per usarla in GitHub aggiungi in Settings →
Secrets and variables → Actions: `ANDROID_KEYSTORE_BASE64` (il file `.jks`
convertito in base64), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`,
`ANDROID_KEY_ALIAS`. Il file `android/app/build.gradle.kts` va poi configurato
per leggere `android/key.properties`: chiedimelo quando arrivi a quel punto e
ti preparo le modifiche.
iPhone. Se offri Google o Meta, Apple chiede anche un accesso alternativo
rispettoso della privacy (di solito "Accedi con Apple"), e l'eliminazione
dell'account dall'app, che c'è già. Verifica le regole all'invio.
4. Prima di annunciare l'app
[ ] Completa e fai verificare `sito/privacy.html` (serve per Meta, Google
Play e App Store). Cancella il riquadro "BOZZA".
[ ] Regole di Firestore pubblicate e dominio aggiunto in Firebase.
[ ] Prova l'app con persone cieche e ipovedenti vere.
[ ] Nell'informativa dichiara che, in alcuni browser, l'audio per il
riconoscimento vocale può essere inviato ai server del fornitore.
[ ] Controlla la pagina del sito con uno screen reader.