# Giftgas-Eskalation (Stationeers Mod)

> [!NOTE]
> Ich bin wie viele andere im Berufsleben tÃ¤tig â€“ danke fÃ¼r euer VerstÃ¤ndnis, dass Updates etwas Zeit in Anspruch nehmen kÃ¶nnen.

> [!WARNING]
> Diese Mod verÃ¤ndert die Schadensberechnung fÃ¼r giftige Gase spÃ¼rbar. Je nach Konfiguration kÃ¶nnen bereits kleinste Gaslecks in kÃ¼rzester Zeit tÃ¶dlich sein.

> [!CAUTION]
> BenÃ¶tigt zwingend **BepInEx** und **StationeersLaunchPad**. Ohne diese beiden Komponenten wird die Mod nicht geladen!

**Mod-Version:** 1.0.0

---

## Funktionsweise

**Giftgas-Eskalation** skaliert den Lungenschaden durch giftige Gase in drei frei konfigurierbaren Prozentstufen, sobald ein einstellbarer Mindest-Gesamtdruck Ã¼berschritten wird.

* **Menschen:** Reagieren auf Schadstoffe (**POL**) und flÃ¼chtige Gase (**VOL**).
* **Zrilianer:** Reagieren auf Schadstoffe (**POL**) und Sauerstoff (**O2**).
* **Mindestschaden:** Ãœber `MinBaseDamagePerTick` lÃ¤sst sich ein fester Grundschaden pro Tick erzwingen, sodass auch bei niedrigem Druck kein â€žharmlosesâ€œ Ausbluten der Vanilla-Formel mehr greift.

---

## Konfiguration

Nach dem ersten Spielstart mit aktiver Mod wird automatisch die Konfigurationsdatei erstellt:
`BepInEx\config\de.bonbonkocher.giftgaseskalation.cfg`

| Parameter | Standardwert | Beschreibung |
| :--- | :---: | :--- |
| `MinPressureKpa` | `1` | Mindest-Gesamtdruck in kPa, ab dem die Eskalation greift |
| `MinBaseDamagePerTick` | `0.05` | Minimaler Grundschaden pro Tick bei niedrigem Druck (`0.0` = reine Vanilla-Formel) |
| `Tier1Percent` / `Tier1Multiplier` | `1` % / `1`x | Stufe 1: Giftgas-Anteil und Schadensmultiplikator |
| `Tier2Percent` / `Tier2Multiplier` | `1.5` % / `2`x | Stufe 2: Giftgas-Anteil und Schadensmultiplikator |
| `Tier3Percent` / `Tier3Multiplier` | `2` % / `3`x | Stufe 3: Giftgas-Anteil und Schadensmultiplikator |

---

## Links

- **GitHub:** [GiftgasEskalation auf GitHub](https://github.com/Bonbonkocher/GiftgasEskalation)
- **Steam Workshop:** *(Link folgt nach VerÃ¶ffentlichung)*

---

## Installation fÃ¼r Spieler

### Voraussetzungen
1. **BepInEx 5.x** im Stationeers-Spielverzeichnis installiert.
2. **StationeersLaunchPad** installiert und aktiv.

### Methode 1: Ãœber den Steam Workshop (Empfohlen)
1. Die Mod im Steam Workshop abonnieren.
2. Stationeers starten.
3. Im HauptmenÃ¼ bzw. im LaunchPad-Fenster die Mod **Giftgas-Eskalation** aktivieren.
4. Spiel einmal neu starten, damit die `.dll` sauber geladen wird.

---

### Methode 2: Manuelle Installation (GitHub Release)
1. Die neueste Version unter [Releases](https://github.com/Bonbonkocher/GiftgasEskalation/releases) herunterladen.
2. Den lokalen `mods`-Ordner von Stationeers Ã¶ffnen (Standardpfad):  
   `C:\Users\<Benutzername>\Documents\My Games\Stationeers\mods\`
3. Einen Ordner `GiftgasEskalation` anlegen und den Inhalt der heruntergeladenen ZIP-Datei (`About\` und `GiftgasEskalation.dll`) dort hinein entpacken.
4. Stationeers starten, die Mod aktivieren und das Spiel neu starten.

---

## Workflow fÃ¼r Entwickler

### Ordnerstruktur

```text
GiftgasEskalation/
â”œâ”€â”€ giftgaseskalation/                  # C#-Quellcode (Harmony-Patch & BepInEx-Plugin)
â”‚   â”œâ”€â”€ GiftgasEskalation.csproj
â”‚   â””â”€â”€ Plugin.cs
â”œâ”€â”€ Scripts/                            # PowerShell-Automatisierung (lokal)
â”‚   â”œâ”€â”€ GitHelferProgramm.ps1           # Release- & Workshop-Manager
â”‚   â”œâ”€â”€ config.txt                      # Projekt- & Workshop-Konfiguration
â”‚   â”œâ”€â”€ version.txt                     # Aktuelle Versionsnummer
â”‚   â””â”€â”€ name.txt                        # Projektname
â”œâ”€â”€ SteamMod/                           # Bereitstellung fÃ¼r Steam Workshop & Release-ZIP
â”‚   â”œâ”€â”€ About/
â”‚   â”‚   â”œâ”€â”€ About.xml
â”‚   â”‚   â”œâ”€â”€ Preview.png
â”‚   â”‚   â””â”€â”€ thumb.png
â”‚   â””â”€â”€ GiftgasEskalation.dll
â”œâ”€â”€ .gitignore
â”œâ”€â”€ GitHelferStart.bat                  # 1-Klick-Starter fÃ¼r den Git/Workshop Manager
â””â”€â”€ README.md
```

### Selbst kompilieren
1. Repository klonen und in den Ordner `giftgaseskalation/` wechseln.
2. Referenzen auf die lokalen Stationeers- und BepInEx-DLLs in `GiftgasEskalation.csproj` prÃ¼fen.
3. Mit `dotnet build -c Release` kompilieren.
4. Die erzeugte `GiftgasEskalation.dll` nach `SteamMod/` (bzw. direkt in den lokalen `mods`-Ordner) kopieren.