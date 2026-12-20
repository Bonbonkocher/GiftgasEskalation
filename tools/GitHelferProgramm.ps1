# ==============================================================================
# STATIONEERS GIT & STEAM WORKSHOP HELFER (PowerShell for Windows)
# Copyright (c) 2026 Jens (Bonbonkocher)
# ==============================================================================

$ORDNER_TOOLS = $PSScriptRoot
$PROJEKT_ROOT = (Get-Item $PSScriptRoot).Parent.FullName
Set-Location $PROJEKT_ROOT

# --- KONFIGURATION LADEN ---
$CONFIG_PFAD = Join-Path $ORDNER_TOOLS "project.json"
$LOCAL_CONFIG_PFAD = Join-Path $ORDNER_TOOLS "local.config.json"
$VDF_PFAD = Join-Path $PROJEKT_ROOT "update_mod.vdf"

if (!(Test-Path $CONFIG_PFAD)) {
    Write-Host "FEHLER: 'tools\project.json' nicht gefunden!" -ForegroundColor Red
    $null = [Console]::ReadKey()
    exit
}

function Load-Config {
    return (Get-Content $CONFIG_PFAD -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Save-Config ($cfg) {
    $json = $cfg | ConvertTo-Json -Depth 5
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($CONFIG_PFAD, $json, $utf8NoBom)
}

function Get-SteamCmdPath {
    # 1. Fester relativer Pfad: github_projekte\steam\steamcmd\steamcmd.exe
    $relativPfad = [System.IO.Path]::GetFullPath((Join-Path $PROJEKT_ROOT "..\..\steamcmd\steamcmd.exe"))
    if (Test-Path $relativPfad) { return $relativPfad }

    # 2. Lokale Fallback-Config pruefen
    if (Test-Path $LOCAL_CONFIG_PFAD) {
        $localCfg = Get-Content $LOCAL_CONFIG_PFAD -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($localCfg.steamCmdPath -and (Test-Path $localCfg.steamCmdPath)) {
            return $localCfg.steamCmdPath
        }
    }

    # 3. Windows PATH pruefen
    $cmd = Get-Command "steamcmd" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    return $null
}

$config = Load-Config
$letzteNachricht = ""
$letzteAktion = "Programm gestartet"

while ($true) {
    $MOD_NAME = $config.projectName
    $verGame = $config.version.versionGame
    $verProj = $config.version.versionProjekt
    $vollVersion = "${verGame}_${verProj}"
    $modOrdnerPfad = Join-Path $PROJEKT_ROOT $config.modFolder

    Clear-Host
    Write-Host "=== Stationeers GitHub & Steam Workshop Manager ===" -ForegroundColor Cyan
    Write-Host "Projekt : $MOD_NAME ($($config.modType))" -ForegroundColor Green
    Write-Host "Version : $vollVersion (Game: $verGame | Projekt: $verProj)" -ForegroundColor Green
    Write-Host "Aktion  : $letzteAktion" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "--------------------------------------------------"
    Write-Host "[0] Status-Datei    - Kurzer Git-Status"
    Write-Host "[1] Pull            - Neueste Dateien von GitHub laden"
    Write-Host "[2] Push (Git)      - Aenderungen auf GitHub hochladen"
    Write-Host "[3] Status-Zeile    - Diff ansehen"
    Write-Host "[4] Build & ZIP     - (C# Build), XML-Version & ZIPs erstellen"
    Write-Host "[5] Release (gh)    - ZIP(s) zu GitHub Releases hochladen"
    if ($config.steam.enabled) {
        Write-Host "[6] Steam Update    - Upload in den Steam Workshop (ID: $($config.steam.workshopId))"
    }
    Write-Host "--------------------------------------------------"
    Write-Host "[V] Version aendern  [N] Name aendern  [Q] Beenden"
    Write-Host ""

    $eingabe = (Read-Host "-> Auswahl").Trim().ToLower()

    switch ($eingabe) {
        "0" {
            Write-Host "`n--- DATEI STATUS ---" -ForegroundColor Yellow
            git status -s
            $letzteAktion = "Status geprueft"
            $null = [Console]::ReadKey()
        }

        "1" {
            Write-Host "`n--- GIT PULL ---" -ForegroundColor Yellow
            git pull
            $letzteAktion = "Pull erledigt"
            $null = [Console]::ReadKey()
        }

        "2" {
            Write-Host "`n--- GIT PUSH ---" -ForegroundColor Yellow
            $msg = Read-Host "Commit-Nachricht (Enter fuer Zeitstempel)"
            if (-not $msg) { $msg = "Update $vollVersion ($(Get-Date -Format 'dd.MM.yyyy HH:mm'))" }
            $letzteNachricht = $msg
            git add .
            git commit -m "$msg"
            git push
            $letzteAktion = "Git Push: $msg"
            $null = [Console]::ReadKey()
        }

        "3" {
            Write-Host "`n--- DETAIL STATUS ---" -ForegroundColor Yellow
            git --no-pager diff
            git --no-pager diff --cached
            $letzteAktion = "Diff geprueft"
            $null = [Console]::ReadKey()
        }

        "4" {
            Write-Host "`n--- BUILD, XML-UPDATE & ZIP ERSTELLUNG ---" -ForegroundColor Yellow
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false

            # 1. Optionaler C#-Build (z. B. fuer GiftgasEskalation)
            if ($config.csharp.enabled -and $config.csharp.csprojPath) {
                $csprojFull = Join-Path $PROJEKT_ROOT $config.csharp.csprojPath
                if (Test-Path $csprojFull) {
                    Write-Host "Kompiliere C#-Projekt ($($config.csharp.csprojPath))..." -ForegroundColor Cyan
                    dotnet build "$csprojFull" -c Release
                    if ($LASTEXITCODE -ne 0) {
                        Write-Host "FEHLER: C#-Build fehlgeschlagen! Breche Packen ab." -ForegroundColor Red
                        $null = [Console]::ReadKey()
                        break
                    }
                } else {
                    Write-Host "WARNUNG: .csproj nicht gefunden unter $csprojFull" -ForegroundColor Red
                }
            }

            # 2. About.xml Name, Version & WorkshopHandle aktualisieren
            $xmlPfad = Join-Path $modOrdnerPfad "About\About.xml"
            if (Test-Path $xmlPfad) {
                $content = Get-Content $xmlPfad -Raw -Encoding UTF8
                if (-not [string]::IsNullOrWhiteSpace($content) -and $content -match '<Version>.*</Version>') {
                    $neuerContent = $content -replace '<Version>.*</Version>', "<Version>$vollVersion</Version>"
                    if ($config.steam.steamName -and $neuerContent -match '<Name>.*</Name>') {
                        $neuerContent = $neuerContent -replace '<Name>.*</Name>', "<Name>$($config.steam.steamName)</Name>"
                    }
                    if ($config.steam.workshopId -and $config.steam.workshopId -ne "0000000000" -and $neuerContent -match '<WorkshopHandle>.*</WorkshopHandle>') {
                        $neuerContent = $neuerContent -replace '<WorkshopHandle>.*</WorkshopHandle>', "<WorkshopHandle>$($config.steam.workshopId)</WorkshopHandle>"
                    }
                    [System.IO.File]::WriteAllText($xmlPfad, $neuerContent, $utf8NoBom)
                    Write-Host "About.xml aktualisiert (Name: $($config.steam.steamName) | Version: $vollVersion)." -ForegroundColor Green
                } else {
                    Write-Host "FEHLER: About.xml ist leer oder hat keinen <Version>-Tag!" -ForegroundColor Red
                }
            } else {
                Write-Host "WARNUNG: About.xml nicht gefunden unter $xmlPfad" -ForegroundColor Red
            }

            # 3. ZIP-Ordner vorbereiten
            $zipOrdner = Join-Path $PROJEKT_ROOT "zip"
            if (!(Test-Path $zipOrdner)) { New-Item -ItemType Directory -Path $zipOrdner -Force | Out-Null }
            Remove-Item (Join-Path $zipOrdner "*.zip") -ErrorAction SilentlyContinue

            # 4. Normale Mod-ZIP bauen (packt ALLES aus Mod/*)
            if ($config.zips.buildModZip) {
                $pfadModZip = Join-Path $zipOrdner "${MOD_NAME}_Mod-$vollVersion.zip"
                $modInhalte = Get-ChildItem -Path $modOrdnerPfad
                if ($modInhalte.Count -gt 0) {
                    Compress-Archive -Path $modInhalte.FullName -DestinationPath $pfadModZip -Force
                    Write-Host "Mod-ZIP erstellt: $(Split-Path $pfadModZip -Leaf)" -ForegroundColor Green
                } else {
                    Write-Host "WARNUNG: Ordner '$($config.modFolder)' ist leer!" -ForegroundColor Red
                }
            }

            # 5. Optionale Hauptspiel-Override-ZIP bauen (nur fuer Stationeers_Deutsch)
            if ($config.zips.buildGameOverrideZip) {
                $langQuelle = Join-Path $modOrdnerPfad "GameData\Language"
                if (Test-Path $langQuelle) {
                    $tempRoot = Join-Path $PROJEKT_ROOT "temp"
                    $tempLangZiel = Join-Path $tempRoot "rocketstation_Data\StreamingAssets\Language"
                    if (Test-Path $tempRoot) { Remove-Item $tempRoot -Recurse -Force }
                    New-Item -ItemType Directory -Path $tempLangZiel -Force | Out-Null
                    
                    Copy-Item -Path "$langQuelle\*" -Destination $tempLangZiel -Recurse -Force
                    $pfadOverrideZip = Join-Path $zipOrdner "$MOD_NAME-$vollVersion.zip"
                    $packQuelle = Join-Path $tempRoot "rocketstation_Data"
                    
                    Compress-Archive -Path $packQuelle -DestinationPath $pfadOverrideZip -Force
                    Remove-Item $tempRoot -Recurse -Force
                    Write-Host "Override-ZIP erstellt: $(Split-Path $pfadOverrideZip -Leaf)" -ForegroundColor Green
                } else {
                    Write-Host "WARNUNG: Sprachordner '$langQuelle' fuer Override-ZIP nicht gefunden!" -ForegroundColor Red
                }
            }

            $letzteAktion = "Build & ZIPs erledigt ($vollVersion)"
            $null = [Console]::ReadKey()
        }

        "5" {
            Write-Host "`n--- GITHUB RELEASE ---" -ForegroundColor Yellow
            $zipOrdner = Join-Path $PROJEKT_ROOT "zip"
            $uploadFiles = @()
            if (Test-Path $zipOrdner) {
                $uploadFiles = @(Get-ChildItem -Path $zipOrdner -Filter "*.zip" | Select-Object -ExpandProperty FullName)
            }

            if ($uploadFiles.Count -gt 0) {
                $tagName = "v$vollVersion"
                Write-Host "Lade $($uploadFiles.Count) Datei(en) als Release '$tagName' hoch..." -ForegroundColor Cyan
                gh release create $tagName @uploadFiles --title "Version $vollVersion" --generate-notes
                $letzteAktion = "GitHub Release $tagName"
            } else {
                Write-Host "Keine ZIP-Dateien in '$zipOrdner' gefunden. Bitte zuerst Punkt [4] ausfuehren!" -ForegroundColor Red
            }
            $null = [Console]::ReadKey()
        }

        "6" {
            if (-not $config.steam.enabled) { continue }
            Write-Host "`n--- STEAM WORKSHOP UPDATE ---" -ForegroundColor Yellow
            $steamNotes = Read-Host "Changenotes (Enter fuer: '$letzteNachricht')"
            if (-not $steamNotes) { $steamNotes = $letzteNachricht }
            if (-not $steamNotes) { $steamNotes = "Update v$vollVersion" }

            $steamNotesClean = ($steamNotes -replace '"', "'") -replace "`r?`n", " "
            $vdfContent = @"
"workshopitem"
{
 "appid"              "$($config.steam.appId)"
 "publishedfileid"    "$($config.steam.workshopId)"
 "contentfolder"      "$modOrdnerPfad"
 "changenotes"        "$steamNotesClean"
}
"@
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText($VDF_PFAD, $vdfContent, $utf8NoBom)

            $steamCmdExe = Get-SteamCmdPath
            if ($steamCmdExe) {
                Write-Host "Nutze SteamCMD: $steamCmdExe" -ForegroundColor Cyan
                Start-Process -FilePath $steamCmdExe -ArgumentList "+login $($config.steam.login)", "+workshop_build_item `"$VDF_PFAD`"", "+quit" -Wait
				
				# Steam-Client sauber neu starten, um Session nach SteamCMD-Login wiederherzustellen
                $steamCmd = Get-Command "steam.exe" -ErrorAction SilentlyContinue
                $steamExe = if ($steamCmd) { $steamCmd.Source } else { "D:\Steam\steam.exe" }

                if ((Get-Process -Name "steam" -ErrorAction SilentlyContinue) -and (Test-Path $steamExe)) {
                    Write-Host "Starte Steam-Client neu, um Verbindung wiederherzustellen..." -ForegroundColor Cyan
                    Start-Process -FilePath $steamExe -ArgumentList "-shutdown"
                    Wait-Process -Name "steam" -Timeout 15 -ErrorAction SilentlyContinue
                    Start-Process -FilePath $steamExe -ArgumentList "-silent"
                }
				
                $letzteAktion = "Steam Update erledigt"
            } else {
                Write-Host "SteamCMD wurde weder unter '..\steamcmd\steamcmd.exe' noch im PATH gefunden!" -ForegroundColor Red
                $manuellerPfad = (Read-Host "Bitte vollen Pfad zur steamcmd.exe eingeben (oder Enter zum Abbrechen)").Trim('"')
                if ($manuellerPfad -and (Test-Path $manuellerPfad)) {
                    $localObj = @{ steamCmdPath = $manuellerPfad } | ConvertTo-Json
                    [System.IO.File]::WriteAllText($LOCAL_CONFIG_PFAD, $localObj, $utf8NoBom)
                    Write-Host "Pfad lokal in 'tools\local.config.json' gespeichert. Bitte [6] erneut starten." -ForegroundColor Green
                }
            }
            $null = [Console]::ReadKey()
        }

        "v" {
            Write-Host "`n--- VERSION AENDERN ---" -ForegroundColor Yellow
            Write-Host "[1] Nur Spielversion aendern (aktuell: $verGame)"
            Write-Host "[2] Nur Projektversion aendern (aktuell: $verProj)"
            Write-Host "[3] Beide aendern"
            $vWahl = (Read-Host "Auswahl").Trim()
            if ($vWahl -eq "1" -or $vWahl -eq "3") {
                $neuGame = (Read-Host "Neue Spielversion (z.B. 0.2.6428.27798)").Trim()
                if ($neuGame) { $config.version.versionGame = $neuGame }
            }
            if ($vWahl -eq "2" -or $vWahl -eq "3") {
                $neuProj = (Read-Host "Neue Projektversion (z.B. 1.0.3)").Trim()
                if ($neuProj) { $config.version.versionProjekt = $neuProj }
            }
            Save-Config $config
            $letzteAktion = "Version -> $($config.version.versionGame)_$($config.version.versionProjekt)"
            Write-Host "Version in project.json gespeichert." -ForegroundColor Green
            Start-Sleep -Milliseconds 800
        }

        "n" {
            $neuName = (Read-Host "Neuer Projekt-Name").Trim()
            if ($neuName) {
                $config.projectName = $neuName
                Save-Config $config
                $letzteAktion = "Name -> $neuName"
                Write-Host "Name in project.json gespeichert." -ForegroundColor Green
                Start-Sleep -Milliseconds 800
            }
        }

        "q" {
            Write-Host "Beende..." -ForegroundColor Gray
            exit
        }
    }
}