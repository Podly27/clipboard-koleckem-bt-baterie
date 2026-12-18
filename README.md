# Clipboard kolečkem a stav baterie BT

*Middle-click Clipboard & Bluetooth Battery*

[Česky](#česky) · [English](#english)

## Česky

Malá aplikace pro macOS, která v horní liště ukazuje baterii Bluetooth myši a klávesnice. Vznikla pro Eternico MV400 a ET-K200FBT1; u jiných zařízení záleží na tom, jak hlásí stav baterie.

**[Stáhnout českou verzi](https://github.com/Podly27/clipboard-koleckem-bt-baterie/releases/latest/download/BT-Battery-CZ.zip)** · [Vydání](https://github.com/Podly27/clipboard-koleckem-bt-baterie/releases)

1. Rozbal ZIP, přesuň **Baterie BT.app** do Aplikací a spusť ji. Balíček je podepsaný lokálně a není notarizovaný společností Apple.
2. Povol Bluetooth pro čtení baterií. Pro kolečko a klávesovou zkratku povol aplikaci v **Nastavení systému → Soukromí a zabezpečení → Zpřístupnění**.
3. Pokud chceš automatické spouštění, přidej aplikaci mezi přihlašovací položky.

- Baterie: zelená nad 30 %, oranžová 21–30 %, červená 0–20 %. Otazník znamená nedostupný údaj. Hodnoty se mohou lišit od Nastavení Bluetooth.
- Krátký stisk kolečka v rozpoznaném textovém poli vloží text ze systémové schránky. Označení textu myší jej v podporovaných aplikacích zkopíruje do stejné schránky. Podržením kolečka zobrazíš až 10 posledních různých textů; historie zůstává jen v paměti do ukončení aplikace.
- **Option nebo Win (Command) + levý Shift** přepíná mezi **Czech** a **US International PC**, pokud jsou oba vstupní zdroje přidané v macOS.

## English

A small macOS menu bar app for Bluetooth mouse and keyboard battery levels. Built for the Eternico MV400 and ET-K200FBT1; other devices depend on whether they report battery levels.

**[Download the English version](https://github.com/Podly27/clipboard-koleckem-bt-baterie/releases/latest/download/BT-Battery-EN.zip)** · [Releases](https://github.com/Podly27/clipboard-koleckem-bt-baterie/releases)

1. Unzip, move **BT Battery.app** to Applications, and launch it. The build is ad-hoc signed and not notarized by Apple.
2. Allow Bluetooth access to read battery levels. For middle-click paste and the keyboard shortcut, grant Accessibility access in **System Settings → Privacy & Security → Accessibility**.
3. Optionally add the app to Login Items.

- Battery colors: green above 30%, orange 21–30%, red 0–20%. A question mark means no reading is available. Readings may differ from Bluetooth Settings.
- A short middle click in a recognized text field pastes text from the system clipboard. Selecting text with the mouse copies it to the same clipboard in supported apps. Hold the middle button to pick from up to 10 recent distinct texts. History is held in memory and cleared when the app quits.
- **Option or Win (Command) + Left Shift** toggles **Czech** and **US International PC** when both input sources are configured.

### Build / Sestavení

macOS 13+ target; universal binaries for Apple Silicon and Intel. Build with Xcode Command Line Tools:

```sh
./build.sh
```

Both ZIP files are written to `dist/`. Install only one language edition at a time; both use the same bundle identifier.

### Novinky 1.5 / Changes in 1.5

- **Stále dostupný:** volitelný pohyb ukazatele o jeden bod každých 30 sekund při nečinnosti. Při psaní, pohybu myši nebo držení tlačítka se neprovádí. Po restartu je vypnutý. Vyžaduje Zpřístupnění; dostupnost v Teams není zaručena.
- Vkládání kolečkem používá jednu operaci Cmd+V místo série událostí po 20 znacích.
- Obnova Bluetooth zařízení po odpojení, omezení stáří údajů a podpora hlášení nabíjení, pokud je zařízení poskytuje.

- **Stay available:** optional one-point pointer movement every 30 seconds while idle. Skips typing, mouse movement, and held mouse buttons. Disabled after restart. Requires Accessibility; Teams availability is not guaranteed.
- Middle-click paste uses a single Cmd+V operation instead of 20-character keyboard-event chunks.
- Bluetooth reconnection handling, reading expiry, and charging-state support when reported by the device.

### Verze 1.6 / Version 1.6

- Oddělená služba baterií a testovatelný model historie; čerstvá přímá BLE měření mají přednost. Podporována jsou explicitně zařízení Eternico MV400 a ET-K200FBT1.
- Vkládání kontroluje cílový proces, revizi schránky a zásah uživatele. Historie má nejvýše 10 položek po 1 MiB, respektuje Concealed/Transient označení a lze ji vymazat z menu.
- Vypnutí kolečka zastaví jeho časovače i zachytávání vstupu. Systémový proces má limit 10 sekund a výstup 8 MiB.
- Screenshoty používají ochranné kontroly, jejichž kompatibilita závisí na macOS/prohlížeči. Neoznačená hesla nelze automaticky bezpečně rozpoznat; před citlivou prací vypněte funkci a vymažte historii.
- Regresní testy: `./test.sh`. Integrační chování Firefoxu, Bluetooth a Teams vyžaduje ruční ověření.

- Separate battery service and testable history model; fresh direct BLE readings take priority. Explicit device support: Eternico MV400 and ET-K200FBT1.
- Paste validates the destination process, clipboard revision and user input. History is capped at ten 1 MiB entries, respects Concealed/Transient markers and can be cleared from the menu.
- Disabling middle-click stops timers and the event tap. System profiler has a 10-second limit and an 8 MiB output cap.
- Screenshot safeguards depend on OS/browser accessibility support. Unmarked passwords cannot be reliably recognized: disable the feature and clear history before sensitive work.
- Run regression tests with `./test.sh`. Firefox, Bluetooth and Teams integration require manual verification.

### Aktualizace / Updates (1.7)
Aplikace kontroluje nejnovější stabilní vydání na GitHubu při spuštění a každých šest hodin. Novou verzi oznámí dialogem a nabídne otevření stránky vydání; nic nestahuje ani neinstaluje sama. Ruční kontrola je v nabídce ikon. Automatické síťové chyby jsou tiché. Kontrola posílá pouze standardní HTTPS požadavek na veřejné GitHub API, nikoli obsah schránky ani údaje o Bluetooth zařízeních.

The app checks the latest stable GitHub release at startup and every six hours. An update dialog offers to open the release page; there are no automatic downloads or installation. Manual checking is available in the icon menus. Automatic network errors are silent. Only a standard HTTPS request is sent to the public GitHub API; no clipboard or Bluetooth device data is sent.
