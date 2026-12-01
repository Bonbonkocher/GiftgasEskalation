# Giftgas-Eskalation (Stationeers Mod)

> [!NOTE]
> Ich bin wie viele andere im Berufsleben tätig – danke für euer Verständnis, dass Updates etwas Zeit in Anspruch nehmen können.

> [!WARNING]
> Diese Mod verändert die Schadensberechnung für giftige Gase spürbar. Je nach Konfiguration können bereits kleinste Gaslecks in kürzester Zeit tödlich sein.

> [!CAUTION]
> Benötigt zwingend **BepInEx** und **StationeersLaunchPad**. Ohne diese beiden Komponenten wird die Mod nicht geladen!

**Mod-Version:** 1.0.0

---

## Funktionsweise

**Giftgas-Eskalation** skaliert den Lungenschaden durch giftige Gase in drei frei konfigurierbaren Prozentstufen, sobald ein einstellbarer Mindest-Gesamtdruck überschritten wird.

* **Menschen:** Reagieren auf Schadstoffe (**POL**) und flüchtige Gase (**VOL**).
* **Zrilianer:** Reagieren auf Schadstoffe (**POL**) und Sauerstoff (**O2**).
* **Mindestschaden:** Über `MinBaseDamagePerTick` lässt sich ein fester Grundschaden pro Tick erzwingen, sodass auch bei niedrigem Druck kein „harmloses“ Ausbluten der Vanilla-Formel mehr greift.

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
- **Steam Workshop:** *(Link folgt nach Veröffentlichung)*

---

## Installation für Spieler

### Voraussetzungen
1. **BepInEx 5.x** im Stationeers-Spielverzeichnis installiert.
2. **StationeersLaunchPad** installiert und aktiv.

### Methode 1: Über den Steam Workshop (Empfohlen)
1. Die Mod im Steam Workshop abonnieren.
2. Stationeers starten.
3. Im Hauptmenü bzw. im LaunchPad-Fenster die Mod **Giftgas-Eskalation** aktivieren.
4. Spiel einmal neu starten, damit die `.dll` sauber geladen wird.

---

### Methode 2: Manuelle Installation (GitHub Release)
1. Die neueste Version unter [Releases](https://github.com/Bonbonkocher/GiftgasEskalation/releases) herunterladen.
2. Den lokalen `mods`-Ordner von Stationeers öffnen (Standardpfad):  
   `C:\Users\<Benutzername>\Documents\My Games\Stationeers\mods\`
3. Einen Ordner `GiftgasEskalation` anlegen und den Inhalt der heruntergeladenen ZIP-Datei (`About\` und `GiftgasEskalation.dll`) dort hinein entpacken.
4. Stationeers starten, die Mod aktivieren und das Spiel neu starten.

---

## Workflow für Entwickler

### Ordnerstruktur

```text
GiftgasEskalation/
├── giftgaseskalation/                  # C#-Quellcode (Harmony-Patch & BepInEx-Plugin)
│   ├── GiftgasEskalation.csproj
│   └── Plugin.cs
├── Scripts/                            # PowerShell-Automatisierung (lokal)
│   ├── GitHelferProgramm.ps1           # Release- & Workshop-Manager
│   ├── config.txt                      # Projekt- & Workshop-Konfiguration
│   ├── version.txt                     # Aktuelle Versionsnummer
│   └── name.txt                        # Projektname
├── SteamMod/                           # Bereitstellung für Steam Workshop & Release-ZIP
│   ├── About/
│   │   ├── About.xml
│   │   ├── Preview.png
│   │   └── thumb.png
│   └── GiftgasEskalation.dll
├── .gitignore
├── GitHelferStart.bat                  # 1-Klick-Starter für den Git/Workshop Manager
└── README.md
```

### Selbst kompilieren
1. Repository klonen und in den Ordner `giftgaseskalation/` wechseln.
2. Referenzen auf die lokalen Stationeers- und BepInEx-DLLs in `GiftgasEskalation.csproj` prüfen.
3. Mit `dotnet build -c Release` kompilieren.
4. Die erzeugte `GiftgasEskalation.dll` nach `SteamMod/` (bzw. direkt in den lokalen `mods`-Ordner) kopieren.