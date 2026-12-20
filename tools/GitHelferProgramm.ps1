# ==============================================================================
# STATIONEERS GIT & STEAM WORKSHOP HELFER (PowerShell for Windows)
# Copyright (c) 2026 Jens (Bonbonkocher)
# ==============================================================================

$ORDNER_TOOLS = $PSScriptRoot
$PROJEKT_ROOT = (Get-Item $PSScriptRoot).Parent.FullName
Set-Location $PROJEKT_ROOT

# --- PFADE & KONSTANTEN ---
$CONFIG_PFAD = Join-Path $ORDNER_TOOLS "project.json"
$LOCAL_CONFIG_PFAD = Join-Path $ORDNER_TOOLS "local.config.json"
$VDF_PFAD = Join-Path $PROJEKT_ROOT "update_mod.vdf"
$LOG_ORDNER = Join-Path $ORDNER_TOOLS "log"
$LOG_LAST_PFAD = Join-Path $ORDNER_TOOLS "release-last.log"
$LOG_AKTIV_PFAD = Join-Path $LOG_ORDNER "release-1.log"
$ABBRUCH_WORT = "c"
$CLIPBOARD_WORT = "v"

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

    # 2. Lokale Fallback-Config prüfen
    if (Test-Path $LOCAL_CONFIG_PFAD) {
        $localCfg = Get-Content $LOCAL_CONFIG_PFAD -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($localCfg.steamCmdPath -and (Test-Path $localCfg.steamCmdPath)) {
            return $localCfg.steamCmdPath
        }
    }

    # 3. Windows PATH prüfen
    $cmd = Get-Command "steamcmd" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    return $null
}

function Update-AboutXml ($modOrdner, $cfg, $versionStr) {
    $xmlPfad = Join-Path $modOrdner "About\About.xml"
    if (Test-Path $xmlPfad) {
        $content = Get-Content $xmlPfad -Raw -Encoding UTF8
        if (-not [string]::IsNullOrWhiteSpace($content) -and $content -match '<Version>.*</Version>') {
            $neuerContent = $content -replace '<Version>.*</Version>', "<Version>$versionStr</Version>"
            if ($cfg.steam.steamName -and $neuerContent -match '<Name>.*</Name>') {
                $neuerContent = $neuerContent -replace '<Name>.*</Name>', "<Name>$($cfg.steam.steamName)</Name>"
            }
            if ($cfg.steam.workshopId -and $cfg.steam.workshopId -ne "0000000000" -and $neuerContent -match '<WorkshopHandle>.*</WorkshopHandle>') {
                $neuerContent = $neuerContent -replace '<WorkshopHandle>.*</WorkshopHandle>', "<WorkshopHandle>$($cfg.steam.workshopId)</WorkshopHandle>"
            }
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText($xmlPfad, $neuerContent, $utf8NoBom)
            Write-Host "About.xml aktualisiert (Name: $($cfg.steam.steamName) | Version: $versionStr)." -ForegroundColor Green
            Write-SessionLog "About.xml aktualisiert: Name=$($cfg.steam.steamName) | Version=$versionStr"
        } else {
            Write-Host "FEHLER: About.xml ist leer oder hat keinen <Version>-Tag!" -ForegroundColor Red
            Write-SessionLog "FEHLER: About.xml leer oder ohne <Version>-Tag"
        }
    } else {
        Write-Host "WARNUNG: About.xml nicht gefunden unter $xmlPfad" -ForegroundColor Red
        Write-SessionLog "WARNUNG: About.xml nicht gefunden: $xmlPfad"
    }
}

# --- LOGGING (5er-Rotation + release-last.log) ---
$config = Load-Config
$logAktiv = $true
if ($null -ne $config.PSObject.Properties["log"]) {
    $logAktiv = [bool]$config.log
}

function Initialize-SessionLog {
    if (-not $logAktiv) {
        if (Test-Path $LOG_LAST_PFAD) {
            Remove-Item $LOG_LAST_PFAD -Force -ErrorAction SilentlyContinue
        }
        return
    }

    if (!(Test-Path $LOG_ORDNER)) {
        New-Item -ItemType Directory -Path $LOG_ORDNER -Force | Out-Null
    }

    # Rotation: 4 -> 5, 3 -> 4, 2 -> 3, 1 -> 2 (ältestes 5 wird überschrieben)
    for ($i = 4; $i -ge 1; $i--) {
        $quelle = Join-Path $LOG_ORDNER "release-$i.log"
        $ziel = Join-Path $LOG_ORDNER "release-$($i + 1).log"
        if (Test-Path $quelle) {
            Move-Item -Path $quelle -Destination $ziel -Force
        }
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    $startHeader = "=== SITZUNG GESTARTET: $(Get-Date -Format 'dd.MM.yyyy HH:mm:ss') ===`r`n"
    $startHeader += "Projekt : $($config.projectName) ($($config.modType))`r`n"
    $startHeader += "Version : $($config.version.versionGame)_$($config.version.versionProjekt)`r`n"
    $startHeader += "--------------------------------------------------`r`n"
    [System.IO.File]::WriteAllText($LOG_AKTIV_PFAD, $startHeader, $utf8NoBom)
    [System.IO.File]::Copy($LOG_AKTIV_PFAD, $LOG_LAST_PFAD, $true)
}

function Mask-Sensitive ($text) {
    if ([string]::IsNullOrEmpty($text)) { return $text }
    $ergebnis = $text
    if ($config.steam -and $config.steam.login) {
        $ergebnis = $ergebnis.Replace([string]$config.steam.login, "***")
    }
    return $ergebnis
}

function Write-SessionLog ($text) {
    if (-not $logAktiv) { return }
    if ([string]::IsNullOrEmpty($text)) { return }
    $sauber = Mask-Sensitive ($text | Out-String).TrimEnd()
    $eintrag = "[$(Get-Date -Format 'HH:mm:ss')] $sauber`r`n"
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::AppendAllText($LOG_AKTIV_PFAD, $eintrag, $utf8NoBom)
    [System.IO.File]::Copy($LOG_AKTIV_PFAD, $LOG_LAST_PFAD, $true)
}

$script:logGeschlossen = $false

function Close-SessionLog {
    if (-not $logAktiv -or $script:logGeschlossen) { return }
    $script:logGeschlossen = $true
    Write-SessionLog "=== SITZUNG BEENDET: $(Get-Date -Format 'dd.MM.yyyy HH:mm:ss') ==="
}

Register-EngineEvent -SourceIdentifier PowerShell.Exiting -Action {
    Close-SessionLog
} | Out-Null

function Read-TextWithOptions ($promptText, $defaultText) {
    $roh = Read-Host $promptText
    $getrimmt = $roh.Trim().ToLower()

    if ($getrimmt -eq $ABBRUCH_WORT) {
        return [PSCustomObject]@{ Status = "Cancel"; Text = "" }
    }

    if ($getrimmt -eq $CLIPBOARD_WORT) {
        $clip = Get-Clipboard -Raw -ErrorAction SilentlyContinue
        if ([string]::IsNullOrWhiteSpace($clip)) {
            Write-Host "WARNUNG: Zwischenablage ist leer!" -ForegroundColor Red
            return [PSCustomObject]@{ Status = "Cancel"; Text = "" }
        }
        Write-Host "`n--- Vorschau aus Zwischenablage ---" -ForegroundColor DarkCyan
        Write-Host $clip
        Write-Host "-----------------------------------" -ForegroundColor DarkCyan
        return [PSCustomObject]@{ Status = "Ok"; Text = $clip.TrimEnd() }
    }

    if ([string]::IsNullOrWhiteSpace($roh)) {
        return [PSCustomObject]@{ Status = "Ok"; Text = $defaultText }
    }

    return [PSCustomObject]@{ Status = "Ok"; Text = $roh }
}

function Read-ConfirmJN ($promptText) {
    while ($true) {
        $antwort = (Read-Host "$promptText (j/n)").Trim().ToLower()
        if ($antwort -eq "j") { return $true }
        if ($antwort -eq "n") { return $false }
        Write-Host "Bitte nur 'j' oder 'n' eingeben." -ForegroundColor Yellow
    }
}

Initialize-SessionLog

$letzteNachricht = ""
$letzteAktion = "Programm gestartet"

while ($true) {
    $MOD_NAME = $config.projectName
    $verGame = $config.version.versionGame
    $verProj = $config.version.versionProjekt
    $vollVersion = "${verGame}_${verProj}"
    $modOrdnerPfad = Join-Path $PROJEKT_ROOT $config.modFolder
    $noteAnzeige = if ($letzteNachricht) { ($letzteNachricht -replace "`r?`n", " | ") } else { "(keine)" }
    $logAnzeige = if ($logAktiv) { "AN (tools\log\release-1.log)" } else { "AUS" }

    Clear-Host
    Write-Host "=== Stationeers GitHub & Steam Workshop Manager ===" -ForegroundColor Cyan
    Write-Host "Projekt : $MOD_NAME ($($config.modType))" -ForegroundColor Green
    Write-Host "Version : $vollVersion (Game: $verGame | Projekt: $verProj)" -ForegroundColor Green
    Write-Host "Aktion  : $letzteAktion" -ForegroundColor Yellow
    Write-Host "Note    : $noteAnzeige" -ForegroundColor DarkCyan
    Write-Host "Log     : $logAnzeige" -ForegroundColor Gray
    Write-Host ""
    Write-Host "--------------------------------------------------"
    Write-Host "[0] Status-Datei    - Kurzer Git-Status"
    Write-Host "[1] Pull            - Neüste Dateien von GitHub laden"
    Write-Host "[2] Push (Git)      - Änderungen auf GitHub hochladen"
    Write-Host "[3] Status-Zeile    - Diff ansehen"
    Write-Host "[4] Build & ZIP     - (C# Build), XML-Version & ZIPs erstellen"
    Write-Host "[5] Release (gh)    - ZIP(s) zu GitHub Releases hochladen"
    if ($config.steam.enabled) {
        Write-Host "[6] Steam Update    - Upload in den Steam Workshop (ID: $($config.steam.workshopId))"
    }
    Write-Host "--------------------------------------------------"
    Write-Host "[V] Version ändern  [N] Name ändern  [Q] Beenden"
    Write-Host ""

    $eingabe = (Read-Host "-> Auswahl").Trim().ToLower()

    switch ($eingabe) {
        "0" {
            Write-Host "`n--- DATEI STATUS ---" -ForegroundColor Yellow
            $out = git status -s 2>&1
            $out | Write-Host
            Write-SessionLog "--- [0] git status -s ---`r`n$($out | Out-String)"
            $letzteAktion = "Status geprüft"
            $null = [Console]::ReadKey()
        }

        "1" {
            Write-Host "`n--- GIT PULL ---" -ForegroundColor Yellow
            $out = git pull 2>&1
            $out | Write-Host
            Write-SessionLog "--- [1] git pull (Exit: $LASTEXITCODE) ---`r`n$($out | Out-String)"
            $letzteAktion = if ($LASTEXITCODE -eq 0) { "Pull erledigt" } else { "FEHLER: Pull ($LASTEXITCODE)" }
            $null = [Console]::ReadKey()
        }

        "2" {
            Write-Host "`n--- GIT PUSH ---" -ForegroundColor Yellow
            $defaultMsg = "Update $vollVersion ($(Get-Date -Format 'dd.MM.yyyy HH:mm'))"
            $res = Read-TextWithOptions "Commit-Nachricht (Enter = Zeitstempel, v = Zwischenablage, c = Abbruch)" $defaultMsg
            if ($res.Status -eq "Cancel") {
                $letzteAktion = "Git Push abgebrochen"
                Start-Sleep -Milliseconds 500
                continue
            }

            $msg = $res.Text
            $letzteNachricht = $msg
            Update-AboutXml $modOrdnerPfad $config $vollVersion

            $addOut = git add . 2>&1
            $addOut | Write-Host

            $tmpMsg = [System.IO.Path]::GetTempFileName()
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText($tmpMsg, $msg, $utf8NoBom)
            $commitOut = git commit -F "$tmpMsg" 2>&1
            $commitExit = $LASTEXITCODE
            Remove-Item $tmpMsg -Force -ErrorAction SilentlyContinue
            $commitOut | Write-Host

            $pushOut = git push 2>&1
            $pushExit = $LASTEXITCODE
            $pushOut | Write-Host

            Write-SessionLog "--- [2] GIT PUSH (Commit-Exit: $commitExit | Push-Exit: $pushExit) ---`r`nCommit: $msg`r`n$($commitOut | Out-String)`r`n$($pushOut | Out-String)"

            if ($pushExit -ne 0) {
                Write-Host "`nFEHLER: Git Push fehlgeschlagen! (Evtl. zuerst [1] Pull ausführen)" -ForegroundColor Red
                $letzteAktion = "FEHLER: Git Push fehlgeschlagen"
            } else {
                Write-Host "`nGit Push erfolgreich." -ForegroundColor Green
                $letzteAktion = "Git Push erledigt"
            }
            $null = [Console]::ReadKey()
        }

        "3" {
            Write-Host "`n--- DETAIL STATUS ---" -ForegroundColor Yellow
            $d1 = git --no-pager diff 2>&1
            $d2 = git --no-pager diff --cached 2>&1
            $d1 | Write-Host
            $d2 | Write-Host
            Write-SessionLog "--- [3] git diff ---`r`n$($d1 | Out-String)`r`n$($d2 | Out-String)"
            $letzteAktion = "Diff geprüft"
            $null = [Console]::ReadKey()
        }

        "4" {
            Write-Host "`n--- BUILD, XML-UPDATE & ZIP ERSTELLUNG ---" -ForegroundColor Yellow
            Write-SessionLog "--- [4] BUILD & ZIP ($vollVersion) ---"

            # 1. Optionaler C#-Build (z. B. für GiftgasEskalation)
            if ($config.csharp.enabled -and $config.csharp.csprojPath) {
                $csprojFull = Join-Path $PROJEKT_ROOT $config.csharp.csprojPath
                if (Test-Path $csprojFull) {
                    Write-Host "Kompiliere C#-Projekt ($($config.csharp.csprojPath))..." -ForegroundColor Cyan
                    $buildOut = dotnet build "$csprojFull" -c Release 2>&1
                    $buildExit = $LASTEXITCODE
                    $buildOut | Write-Host
                    Write-SessionLog "dotnet build (Exit: $buildExit):`r`n$($buildOut | Out-String)"
                    if ($buildExit -ne 0) {
                        Write-Host "FEHLER: C#-Build fehlgeschlagen! Breche Packen ab." -ForegroundColor Red
                        $letzteAktion = "FEHLER: C#-Build ($buildExit)"
                        $null = [Console]::ReadKey()
                        break
                    }
                } else {
                    Write-Host "WARNUNG: .csproj nicht gefunden unter $csprojFull" -ForegroundColor Red
                    Write-SessionLog "WARNUNG: .csproj nicht gefunden: $csprojFull"
                }
            }

            # 2. About.xml Name, Version & WorkshopHandle aktualisieren
            Update-AboutXml $modOrdnerPfad $config $vollVersion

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
                    Write-SessionLog "Mod-ZIP erstellt: $pfadModZip"
                } else {
                    Write-Host "WARNUNG: Ordner '$($config.modFolder)' ist leer!" -ForegroundColor Red
                    Write-SessionLog "WARNUNG: Mod-Ordner leer: $modOrdnerPfad"
                }
            }

            # 5. Optionale Hauptspiel-Override-ZIP bauen (nur für Stationeers_Deutsch)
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
                    Write-SessionLog "Override-ZIP erstellt: $pfadOverrideZip"
                } else {
                    Write-Host "WARNUNG: Sprachordner '$langQuelle' für Override-ZIP nicht gefunden!" -ForegroundColor Red
                    Write-SessionLog "WARNUNG: Sprachordner nicht gefunden: $langQuelle"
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
                if (-not (Read-ConfirmJN "Release '$tagName' mit $($uploadFiles.Count) Datei(en) wirklich erstellen?")) {
                    Write-Host "GitHub Release abgebrochen." -ForegroundColor Yellow
                    $letzteAktion = "GitHub Release abgebrochen"
                    Start-Sleep -Milliseconds 600
                    continue
                }

                Write-Host "Lade $($uploadFiles.Count) Datei(en) als Release '$tagName' hoch..." -ForegroundColor Cyan
                $ghOut = gh release create $tagName @uploadFiles --title "Version $vollVersion" --generate-notes 2>&1
                $ghExit = $LASTEXITCODE
                $ghOut | Write-Host
                Write-SessionLog "--- [5] GITHUB RELEASE $tagName (Exit: $ghExit) ---`r`n$($ghOut | Out-String)"

                if ($ghExit -ne 0) {
                    Write-Host "`nFEHLER: GitHub Release fehlgeschlagen! (Tag evtl. schon vorhanden oder gh-Auth prüfen)" -ForegroundColor Red
                    $letzteAktion = "FEHLER: GitHub Release $tagName"
                } else {
                    Write-Host "`nGitHub Release erfolgreich." -ForegroundColor Green
                    $letzteAktion = "GitHub Release $tagName"
                }
            } else {
                Write-Host "Keine ZIP-Dateien in '$zipOrdner' gefunden. Bitte zuerst Punkt [4] ausführen!" -ForegroundColor Red
            }
            $null = [Console]::ReadKey()
        }

        "6" {
            if (-not $config.steam.enabled) { continue }
            Write-Host "`n--- STEAM WORKSHOP UPDATE ---" -ForegroundColor Yellow
            $fallbackNote = if ($letzteNachricht) { $letzteNachricht } else { "Update v$vollVersion" }
            $res = Read-TextWithOptions "Changenote (Enter = letzte/Standard, v = Zwischenablage, c = Abbruch)" $fallbackNote
            if ($res.Status -eq "Cancel") {
                $letzteAktion = "Steam Update abgebrochen"
                Start-Sleep -Milliseconds 500
                continue
            }

            $steamNotes = $res.Text
            $letzteNachricht = $steamNotes
            $steamNotesClean = ($steamNotes -replace '"', "'") -replace "`r?`n", " "

            $previewKandidaten = @(
                (Join-Path $modOrdnerPfad "About\thumb.jpg"),
                (Join-Path $modOrdnerPfad "About\thumb.png"),
                (Join-Path $modOrdnerPfad "thumb.jpg"),
                (Join-Path $modOrdnerPfad "thumb.png")
            )
            $previewPfad = $previewKandidaten | Where-Object { Test-Path $_ } | Select-Object -First 1

            $previewZeile = ""
            if ($previewPfad) {
                $previewZeile = "`n `"previewfile`"        `"$previewPfad`""
                Write-Host "Nutze Vorschaubild: $previewPfad" -ForegroundColor Cyan
            } else {
                Write-Host "Kein thumb.jpg/thumb.png gefunden - Steam behält das alte Vorschaubild." -ForegroundColor DarkYellow
            }

            $vdfContent = @"
"workshopitem"
{
 "appid"              "$($config.steam.appId)"
 "publishedfileid"    "$($config.steam.workshopId)"
 "contentfolder"      "$modOrdnerPfad"$previewZeile
 "changenote"         "$steamNotesClean"
}
"@
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText($VDF_PFAD, $vdfContent, $utf8NoBom)
            Write-SessionLog "--- [6] STEAM VDF ---`r`n$vdfContent"

            $steamCmdExe = Get-SteamCmdPath
            if ($steamCmdExe) {
                Write-Host "Nutze SteamCMD: $steamCmdExe" -ForegroundColor Cyan
                $steamOut = & $steamCmdExe "+login" "$($config.steam.login)" "+workshop_build_item" "$VDF_PFAD" "+quit" 2>&1
                $steamExit = $LASTEXITCODE
                $steamOut | Write-Host
                Write-SessionLog "--- [6] STEAMCMD OUTPUT (Exit: $steamExit) ---`r`n$($steamOut | Out-String)"

                # Steam-Client sauber neu starten, um Session nach SteamCMD-Login wiederherzustellen
                $steamCmd = Get-Command "steam.exe" -ErrorAction SilentlyContinue
                $steamExe = if ($steamCmd) { $steamCmd.Source } else { "D:\Steam\steam.exe" }

                if ((Get-Process -Name "steam" -ErrorAction SilentlyContinue) -and (Test-Path $steamExe)) {
                    Write-Host "Starte Steam-Client neu, um Verbindung wiederherzustellen..." -ForegroundColor Cyan
                    Start-Process -FilePath $steamExe -ArgumentList "-shutdown"
                    Wait-Process -Name "steam" -Timeout 15 -ErrorAction SilentlyContinue
                    Start-Process -FilePath $steamExe -ArgumentList "-silent"
                }

                if ($steamExit -ne 0) {
                    Write-Host "`nFEHLER: SteamCMD meldete Exit-Code $steamExit!" -ForegroundColor Red
                    $letzteAktion = "FEHLER: Steam Update ($steamExit)"
                } else {
                    Write-Host "`nSteam Update erfolgreich." -ForegroundColor Green
                    $letzteAktion = "Steam Update erledigt"
                }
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
            Write-Host "`n--- VERSION ÄNDERN ---" -ForegroundColor Yellow
            Write-Host "[1] Nur Spielversion ändern (aktuell: $verGame)"
            Write-Host "[2] Nur Projektversion ändern (aktuell: $verProj)"
            Write-Host "[3] Beide ändern"
            $vWahl = (Read-Host "Auswahl (c = Abbruch)").Trim().ToLower()
            if ($vWahl -eq $ABBRUCH_WORT) {
                $letzteAktion = "Versionsänderung abgebrochen"
                Start-Sleep -Milliseconds 500
                continue
            }

            $zielGame = $config.version.versionGame
            $zielProj = $config.version.versionProjekt

            if ($vWahl -eq "1" -or $vWahl -eq "3") {
                $neuGame = (Read-Host "Neue Spielversion (Enter = unverändert, c = Abbruch)").Trim()
                if ($neuGame.ToLower() -eq $ABBRUCH_WORT) {
                    $letzteAktion = "Versionsänderung abgebrochen"
                    Start-Sleep -Milliseconds 500
                    continue
                }
                if ($neuGame) { $zielGame = $neuGame }
            }

            if ($vWahl -eq "2" -or $vWahl -eq "3") {
                $neuProj = (Read-Host "Neue Projektversion (Enter = unverändert, c = Abbruch)").Trim()
                if ($neuProj.ToLower() -eq $ABBRUCH_WORT) {
                    $letzteAktion = "Versionsänderung abgebrochen"
                    Start-Sleep -Milliseconds 500
                    continue
                }
                if ($neuProj) { $zielProj = $neuProj }
            }

            $config.version.versionGame = $zielGame
            $config.version.versionProjekt = $zielProj
            Save-Config $config
            $letzteAktion = "Version -> ${zielGame}_${zielProj}"
            Write-SessionLog $letzteAktion
            Write-Host "Version in project.json gespeichert." -ForegroundColor Green
            Start-Sleep -Milliseconds 800
        }

        "n" {
            $neuName = (Read-Host "Neuer Projekt-Name (Enter = unverändert, c = Abbruch)").Trim()
            if ($neuName.ToLower() -eq $ABBRUCH_WORT) {
                $letzteAktion = "Namensänderung abgebrochen"
                Start-Sleep -Milliseconds 500
                continue
            }
            if ($neuName) {
                $config.projectName = $neuName
                Save-Config $config
                $letzteAktion = "Name -> $neuName"
                Write-SessionLog $letzteAktion
                Write-Host "Name in project.json gespeichert." -ForegroundColor Green
                Start-Sleep -Milliseconds 800
            }
        }

        "q" {
            Close-SessionLog
            Write-Host "Beende..." -ForegroundColor Gray
            exit
        }
    }
}