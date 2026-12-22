# Blindspot – account, sicurezza e pubblicazione

## 1. Come funziona (in breve)
- **Senza account**: tutto resta sul dispositivo. Rubrica e flussi sono
  nell'archivio sicuro del sistema (Keychain, Keystore, DPAPI...); le
  impostazioni sono preferenze locali.
- **Con account** (Google, Meta o email+password): rubrica, flussi e
  impostazioni si sincronizzano tra i dispositivi. La rubrica si sincronizza
  solo se l'utente attiva l'interruttore.
- **Connetti/disconnetti quando vuoi**: disconnettendosi i dati restano sul
  dispositivo. Ci sono anche "Elimina i dati da questo dispositivo" ed
  "Elimina account e dati nel cloud" (con conferma dell'identità).
- **Conflitti**: vale l'ultima modifica. Al primo accesso i dati locali e
  quelli dell'account vengono uniti (per le impostazioni vince l'account).

## 2. Cosa è protetto, e cosa no
Protetto:
- Le password non passano dal tuo codice: le gestisce Firebase Authentication.
- Nel cloud ogni utente vede solo il proprio documento (`firestore.rules`).
- Tutto ciò che arriva dal cloud viene controllato prima dell'uso (tipi,
  lunghezze, intervalli, formato dei numeri).
- I messaggi di errore non rivelano se un'email è registrata.
- Password minime di 10 caratteri; cancellazione account con riautenticazione.
- Nessuna chiave segreta nell'app. Le chiavi in `firebase_options.dart`
  identificano il progetto ma NON sono segrete: la protezione sono le regole
  di Firestore (e, più avanti, Firebase App Check).

Limiti onesti:
- Sul **Web** l'archivio sicuro offre una protezione più debole che sulle app.
- Il cloud cifra i dati in transito e a riposo, ma NON è cifratura end-to-end:
  chi amministra il progetto Firebase tecnicamente può leggere i dati.
- Il blocco con impronta/PIN all'apertura dell'app non c'è ancora.
- Un telefono con root, o un PC già compromesso, resta un rischio.
- Su **Windows e Linux** il login con Google/Meta in genere non è supportato
  da Firebase: l'app mostra un messaggio e propone email e password.
  Su **Linux** Firebase non è supportato: l'app funziona solo in locale.

## 3. Attivare gli account (Firebase, piano gratuito)
Il piano Spark non richiede carta di credito. Limiti gratuiti di Firestore
(verificati sul sito Firebase): 1 GiB di dati, 50.000 letture e 20.000 scritture
al giorno. Email e accesso social sono a costo zero; l'accesso con SMS invece
è a pagamento e noi non lo usiamo.

1. console.firebase.google.com → Crea progetto.
2. Build → Authentication → Inizia → metodi di accesso: attiva
   **Email/Password** e **Google**. In Impostazioni → Domini autorizzati
   aggiungi il tuo dominio.
3. Build → Firestore Database → Crea database → scegli una regione europea
   → modalità produzione. Scheda **Regole**: incolla `firestore.rules` e Pubblica.
4. Nel terminale:

       npm install -g firebase-tools
       dart pub global activate flutterfire_cli
       firebase login
       flutterfire configure

   Scegli il progetto e le piattaforme. Il comando crea `lib/firebase_options.dart`
   al posto del segnaposto.
5. Android: aggiungi le impronte SHA-1 e SHA-256 nelle impostazioni del
   progetto Firebase (`cd android` poi `gradlew signingReport`).
6. Riavvia l'app e prova: Impostazioni → Account.

## 4. Attivare Meta (Facebook)
1. developers.facebook.com → Crea app → aggiungi il caso d'uso
   "Autenticazione e richiesta di dati con Facebook Login".
2. Copia ID app e Chiave segreta in Firebase → Authentication → metodo di
   accesso Facebook. Firebase mostra un "URI di reindirizzamento OAuth":
   incollalo in Meta, tra gli URI di reindirizzamento OAuth validi.
3. Le autorizzazioni `public_profile` ed `email` non richiedono revisione,
   ma per portare l'app in modalità **Live** Meta chiede un URL
   dell'informativa sulla privacy, e per l'UE anche un URL o una procedura per
   la cancellazione dei dati. Finché l'app è in sviluppo, possono accedere solo
   le persone che hanno un ruolo nell'app.

## 5. Prima di pubblicare
- **Informativa privacy** online, in italiano, che spieghi quali dati
  raccogli (email, impostazioni, flussi, eventualmente rubrica), dove sono,
  e come cancellarli. Gli utenti dell'app sono probabilmente persone con
  disabilità: i dati sulla salute o sulla disabilità sono trattati in modo
  speciale dal GDPR. Fatti consigliare da un professionista della privacy.
- **Apple**: le app con creazione di account devono permettere di eliminarlo
  dall'app (c'è). Se offri Google o Meta su iPhone, Apple chiede anche un
  altro metodo di accesso rispettoso della privacy, tipicamente "Accedi con
  Apple": verifica le regole al momento dell'invio.
- **Pulsanti Google e Meta**: per la pubblicazione usa i pulsanti ufficiali,
  perché i due marchi hanno linee guida di stile.

## 6. Rinforzi consigliati
**Android** (`android/app/src/main/AndroidManifest.xml`), nel tag `<application>`:

    android:allowBackup="false"
    android:usesCleartextTraffic="false"

**Sito web**: imposta queste intestazioni sul tuo hosting.

    Strict-Transport-Security: max-age=31536000; includeSubDomains
    X-Content-Type-Options: nosniff
    Referrer-Policy: strict-origin-when-cross-origin
    X-Frame-Options: DENY
    Permissions-Policy: microphone=(self), camera=(self), geolocation=()

Non impostare `Cross-Origin-Opener-Policy: same-origin`: può bloccare la
finestra di accesso con Google e Meta. Una Content-Security-Policy si può
aggiungere dopo, ma va provata con attenzione perché Flutter Web ha esigenze
particolari.

**Più avanti**: Firebase App Check (blocca le richieste che non vengono dalla
tua app), blocco con impronta/PIN, cifratura end-to-end della rubrica.
