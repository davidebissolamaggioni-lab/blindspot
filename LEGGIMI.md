# Blindspot – aggiornamento 5: account, sicurezza, schermi di ogni tipo

## 1. Installa i pacchetti
Nel terminale PowerShell, dentro C:\dev\blindspot:

    flutter pub add firebase_core firebase_auth cloud_firestore flutter_secure_storage
    flutter pub add flutter_localizations --sdk=flutter

## 2. Copia i file
- Sostituisci la cartella `lib` con quella di questo pacchetto.
- Copia `firestore.rules` e `SICUREZZA.md` nella cartella del progetto.

## 3. Web: lingua della pagina (una riga)
In `web/index.html` cambia `<html>` in `<html lang="it">`.
Serve agli screen reader per leggere la pagina con la voce italiana.

## 4. Avvia
    flutter clean
    flutter pub get
    flutter run -d chrome

L'app parte SUBITO anche se non hai ancora configurato Firebase: in quel caso
la schermata Account dice che l'accesso non è attivo e tutto resta in locale.
Per attivare gli account segui i passi in SICUREZZA.md (circa 20 minuti).

## Se la compilazione Android si lamenta di minSdk
In `android/app/build.gradle` (o `.kts`) imposta `minSdk = 23`.
