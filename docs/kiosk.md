# Kiosk, WebView i proves d'estabilitat

El kiosk (`local.homedashboard.kiosk`) és una app mínima amb un WebView a pantalla completa. Fa de HOME del marc i obre la URL que li diem; ara, la de [Home Assistant](homeassistant.md).

## Kiosk

```bash
ANDROID_HOME=~/Android/Sdk scripts/build-kiosk.sh   # genera kiosk/build/kiosk.apk
adb install -r kiosk/build/kiosk.apk
adb shell pm enable local.homedashboard.kiosk/.Home
adb shell cmd package set-home-activity local.homedashboard.kiosk/.Home   # espereu uns 30 s abans de reiniciar
```

- **Canviar la URL** (es desa): `adb shell am start -n local.homedashboard.kiosk/.MainActivity --es url "<URL>"`. Amb `--es url ""` torna a la pàgina empaquetada (rellotge i prova del tàctil).
- **Logs:** `adb logcat -s HomeDashboard chromium`
- **Només navega dins de l'origen de la URL:** la resta d'enllaços es bloquegen.
- **Si el servidor no respon o dona un error 5xx,** mostra «Esperant el servidor…» i ho torna a provar cada 5 s. També recarrega la pàgina cada 24 h.
- **Si el kiosk mor,** Android el torna a engegar en 1 o 2 s, perquè és el HOME. En aquest marc, amb poca RAM, el renderitzador corre dins del mateix procés i, si falla, mor tota l'app. La recuperació del renderitzador que té el codi només actua en dispositius que l'executen a part.
- **Desfer:** `adb uninstall local.homedashboard.kiosk` i `scripts/harden.sh revert uhale`. Es perden la URL i la sessió de HA.

El marc porta la versió **0.4** des del 2026-12-29. Conserveu `~/.android/debug.keystore`: amb una altra clau, `adb install -r` falla i cal desinstal·lar el kiosk, que esborra la URL i la sessió de HA. És el que va passar amb la 0.3 (còpia a `backups/kiosk/`), signada amb una clau que ja no tenim.

## WebView

El de fàbrica és Chromium 74, massa antic. El 2026-11-14 s'hi va instal·lar el **156.0.8078.47** (prebuilt arm de LineageOS), sense tocar `/system`. Cal un [backup verificat](backup.md).

```bash
scripts/webview.sh status
scripts/webview.sh install /ruta/al/webview.apk   # comprova l'APK, el re-signa amb la testkey d'AOSP i l'instal·la
scripts/webview.sh revert                         # torna a la 74
```

- L'APK ha de ser `com.android.webview`, `armeabi-v7a`, amb `minSdkVersion` ≤ 29 i `versionCode` > 373018605.
- El de LineageOS (`android_external_chromium-webview_prebuilt_arm`) es baixa amb `git lfs pull`; des de la web de GitHub només s'obté el punter de text.
- Si la instal·lació es queda a `Performing Streamed Install`, és la lentitud d'usbipd. Instal·leu `<apk>-signed.apk` amb l'`adb.exe` de Windows ([wsl-setup.md](wsl-setup.md#problemes-habituals)) i afegiu la línia a `changes.jsonl` a mà.

## Proves d'estabilitat

```bash
scripts/soak.sh --minutes 120 --label ha-2h
scripts/soak.sh --minutes 480 --label ha-night
```

El resultat va a `diagnostics/soak-<data>-<etiqueta>/`. Criteris:

- 0 morts del renderitzador, 0 reinicis del kiosk i 0 errors de càrrega.
- `MemAvailable` mínim ≥ 100 MB (el marc té 1 GB de RAM).

El `SUMMARY.txt` els comprova. A mà cal mirar que les captures mostrin la pàgina sencera i amb dades actuals, i que el PSS no creixi.

Amb el WebView 156, les proves de novembre de 2026 amb altres dashboards (fins a 8 h) no van tenir cap mort: `MemAvailable` mínim de 323 MB i PSS màxim de 318 MB. Amb Home Assistant, la prova de 2 h del 2026-12-29 (kiosk 0.3) tampoc: `MemAvailable` mínim de 341 MB i PSS estable, amb un màxim de 270 MB. La de 8 h de la nit del 29 al 30, ja amb el kiosk 0.4, també ha passat: mínim de 319 MB, PSS màxim de 277 MB i cap incident.
