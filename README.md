# FeWo Vidi Apartments

Flutter-App (Android/iOS/Web) zum Schreiben von Rechnungen (mit auswählbarer MwSt) für Ferienwohnung-Vermietung.
Inklusive PDF-Generierung und optionalem Wasserzeichen (JPG/PNG) pro Rechnung.

## Features (MVP)
- Gastgeber-/Firmendaten (Settings)
- Wohnungen, Kunden, Buchungen und Rechnungen in lokaler DB (Hive) gespeichert (offline-fähig)
- Rechnungsnummer automatisch: `YYYY-0001`, `YYYY-0002`, ...
- Netto/MwSt/Brutto Berechnung (MwSt-Satz auswählbar je Rechnung)
- PDF exportieren / drucken / teilen (je nach Plattform)
- Wasserzeichen (JPG/PNG) pro Rechnung auswählbar und im PDF als Hintergrund dargestellt

## Starten
```bash
flutter pub get
flutter run -d chrome   # Web
# oder
flutter run             # Android/iOS Simulator/Device
```

## Build (Beispiele)
```bash
flutter build web
flutter build apk
flutter build ios
```

> Hinweis: Diese App ist eine solide MVP-Basis. Wenn du E-Mail-Versand, Multi-User, Cloud-Sync, lexoffice/DATEV Export usw. willst, kann man das als nächsten Schritt ergänzen.
