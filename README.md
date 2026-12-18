# Unbound (iOS)

Natywna, w pełni offline aplikacja na iPhone'a (SwiftUI + SwiftData, iOS 17+) wspierająca wychodzenie z problematycznego używania pornografii. Zaprojektowana do instalacji przez **SideStore** z użyciem darmowego Apple ID.

---

## Najważniejsze cechy

- **100% offline i prywatnie**: brak serwerów, kont, analityki i zewnętrznych SDK. Wszystkie dane zostają na urządzeniu.
- **Dyskrecja**: ciemny motyw, neutralny widget (`Postęp` / `Licznik`), neutralne powiadomienia lokalne, blokada Face ID / kodu oraz zasłona w przełączniku aplikacji.
- **Licznik bez zawstydzania**: aktualna seria, najdłuższa seria, łączna liczba czystych dni, kalendarz i historia. Potknięcie nie kasuje historii ani wcześniejszych czystych dni.
- **Narzędzia kryzysowe ("Mam głód")**: 10-minutowy timer *urge surfing*, animowane ćwiczenie oddechowe (4-4-6 i 4-4-4-4), lista własnych powodów oraz lista czynności zastępczych.
- **Codzienny check-in i statystyki**: nastrój, siła głodu, sen, wyzwalacze, wykresy pór dnia i dni tygodnia o najwyższym ryzyku.
- **Plany "Jeśli X, to Y" i ćwiczenia CBT/ACT**: interaktywne kroki (HALT, defuzja myśli, przerwanie spirali wstydu, kompas wartości).
- **Partner odpowiedzialności**: wyłącznie ręczne wysyłanie wybranej lub edytowanej wiadomości przez systemowy Share Sheet.
- **Safari Content Blocker**: edytowalna lista domen + instrukcja warstw ochrony + sekcja **Pomoc** (kiedy udać się do psychoterapeuty lub seksuologa, numery **112** i **800 70 2222**).

---

## Instalacja przez SideStore (darmowe Apple ID)

1. Prześlij plik `dist/Postep.ipa` na iPhone'a (np. przez AirDrop lub aplikację Pliki).
2. Upewnij się, że na iPhonie masz skonfigurowany i aktywny **SideStore** (z włączonym tunelem VPN / StosVPN wg aktualnej dokumentacji SideStore).
3. Otwórz **SideStore** → zakładka **My Apps** → kliknij `+` w lewym górnym rogu i wybierz plik `Postep.ipa`.
4. Gdy SideStore zapyta o **App ID / Extensions**:
   - Zezwól na zachowanie rozszerzeń (Widget i Safari Content Blocker) — aplikacja mieści się dokładnie w limicie 3 App ID (`Unbound`, `UnboundWidget`, `UnboundContentBlocker`).
   - Pamiętaj, że darmowe Apple ID ma tygodniowy limit **10 nowych App ID** w ramach ostatnich 7 dni i limit **3 aktywnie zainstalowanych podpisanych aplikacji** jednocześnie (wliczając sam SideStore).
5. Po instalacji na iPhonie przejdź do **Ustawienia → Ogólne → VPN i zarządzanie urządzeniami** i zaufaj swojemu certyfikatowi deweloperskiemu (jeśli to pierwsza aplikacja z tego Apple ID).

---

## Odświeżanie co 7 dni

Aplikacje podpisane darmowym kontem Apple ID wygasają po **7 dniach**.

- Włącz w SideStore automatyczne odświeżanie w tle (jeśli skonfigurowane) lub **raz na 5–6 dni** uruchom SideStore (z aktywnym lokalnym VPN wymaganym przez SideStore), wejdź w **My Apps** i stuknij **Refresh All** albo wskaźnik liczby dni przy aplikacji **Unbound**.
- Odświeżenie aktualizuje podpis na kolejne 7 dni **bez utraty lokalnych danych** w SwiftData.
- Jeśli minie pełne 7 dni i aplikacja przestanie się otwierać, nie usuwaj jej z ekranu głównego — po prostu odśwież ją w SideStore lub zainstaluj ponownie tę samą wersję, aby zachować dane.

---

## Włączenie Safari Content Blockera oraz dodatkowe warstwy ochrony

### 1. Rozszerzenie w Safari
1. Otwórz aplikację **Unbound** przynajmniej raz (zainicjuje listę domen).
2. Na iPhonie przejdź do **Ustawienia → Aplikacje → Safari → Rozszerzenia**.
3. Włącz **Unbound Blocker** oraz ustaw uprawnienia dla witryn na **Pozwalaj** (Wszystkie witryny).
4. Wróć do **Unbound → Więcej → Blokada Safari i DNS** i kliknij **Odśwież**, aby potwierdzić status i zsynchronizować reguły.

### 2. Czas przed ekranem (wbudowany filtr iOS)
1. Otwórz **Ustawienia → Czas przed ekranem → Ograniczaj treść i prywatność**.
2. Włącz przełącznik na górze ekranu.
3. Wejdź w **Sklep iTunes, App Store, internet → Treści w internecie** i wybierz **Ogranicz witryny dla dorosłych**.

### 3. DNS `1.1.1.3` (Cloudflare for Families)
- **W domowym Wi-Fi**: **Ustawienia → Wi-Fi** → stuknij `(i)` przy swojej sieci → **Konfiguruj DNS → Ręcznie** → usuń obecne serwery i dodaj `1.1.1.3` oraz `1.0.0.3`.
- **W sieci komórkowej (LTE/5G)**: ustawienia DNS w Wi-Fi nie działają poza Wi-Fi. Możesz zainstalować profil szyfrowanego DNS (DoH) wskazujący na `security.cloudflare-dns.com` lub ustawić filtrację bezpośrednio na domowym routerze.

### Czego blokada NIE obejmuje (uczciwe ograniczenia)
- **Safari Content Blocker działa tylko w Safari** (i widokach `SFSafariViewController`). Nie blokuje stron otwieranych w wbudowanych przeglądarkach innych aplikacji (Reddit, X/Twitter, Telegram, Instagram) ani innych przeglądarek z App Store.
- Z powodu ograniczeń **darmowego Apple ID** (brak dostępu do `FamilyControls`, `NetworkExtension` i MDM) aplikacja nie może blokować dostępu na poziomie całego systemu ani uniemożliwić wyłączenia rozszerzenia lub zmiany DNS w Ustawieniach.
- Blokada techniczna pełni rolę tarcia i opóźnienia impulsu, dając Ci czas na reakcję planem **„Jeśli X, to Y”** lub narzędziem **„Mam głód”**.

---

## Budowanie ze źródeł (macOS + Xcode)

```bash
# 1. Wygenerowanie projektu Xcode (nie wymaga XcodeGen)
python3 scripts/generate_xcodeproj.py

# 2. Testy logiki (UnboundCore)
swift test --package-path Packages/UnboundCore

# 3. Zbudowanie dist/Postep.ipa (Release iphoneos)
bash scripts/build_ipa.sh
```
