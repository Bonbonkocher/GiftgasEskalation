NeueProjekte/
├── Mod/                        # Der saubere Build-Ordner (alles hier drin geht 1:1 an Steam / in die Mod-ZIP)
│   └── About/
│       └── About.xml           # Leere Basis-Vorlage für Stationeers
├── src/                        # Optional: Nur für C#-Quellcode (.csproj, .cs), falls es eine Code-Mod wird
├── docs/                       # Screenshots, Steam-Beschreibungstexte, Notizen
├── tools/                      # <--- DER MASCHINENRAUM (1:1 kopierbar für jedes Projekt)
│   ├── Stationeers-Helfer.ps1  # Hauptskript (Menü, Git, ZIP-Builder, SteamCMD-Upload)
│   ├── project.json            # Projekt-Steuerdatei (Name, Typ, Steam-ID, ZIP-Optionen)
│   └── steam_template.vdf      # Vorlage für SteamCMD (Platzhalter werden vom PS1-Skript gefüllt)
├── Start-Helfer.bat            # Starter per Doppelklick im Root
├── .gitignore                  # Schützt Git vor lokalen Configs, Build-ZIPs und Visual-Studio-Müll
├── CHANGELOG.md                # Standard-Vorlage für deine Versionshistorie
├── LICENSE                     # Deine Standard-Lizenz
└── README.md                   # Standard-Vorlage für die Projektbeschreibung