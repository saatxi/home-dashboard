# Kiosk, WebView i proves d'estabilitat

El kiosk (`local.homedashboard.kiosk`) és una app mínima amb un WebView a pantalla completa. Fa de HOME del marc i obre la URL que li diem; ara, la de [Home Assistant](homeassistant.md).

## Kiosk

```bash
scripts/build-kiosk.sh                         # genera kiosk/build/kiosk.apk
adb install -r kiosk/build/kiosk.apk
adb shell pm enable local.homedashboard.kiosk/.Home
adb shell cmd package set-home-activity local.homedashboard.kiosk/.Home   # espereu uns 30 s abans de reiniciar
```

- **Canviar la URL** (es desa): `adb shell am start -n local.homedashboard.kiosk/.MainActivity --es url "<URL>"`. Amb `--es url ""` torna a la pàgina empaquetada (rellotge i prova del tàctil).
- **Logs:** `adb logcat -s HomeDashboard chromium`
- **Només navega dins de l'origen de la URL:** la resta d'enllaços es bloquegen.
- **Si el servidor no respon,** mostra «Esperant el servidor…» i ho torna a provar cada 5 s.
- **Si mor el renderitzador,** recrea el WebView. A partir de 3 morts en 10 minuts espera 1, 2, 4… fins a 30 minuts. També recarrega la pàgina cada 24 h.
- **Desfer:** `adb uninstall local.homedashboard.kiosk` i `scripts/harden.sh revert uhale`. Es perden la URL i la sessió de HA.

> **Pendent (2026-12-29):** el marc encara porta la versió del 8 de novembre, sense la recuperació del renderitzador, la recàrrega diària ni el reintent en errors HTTP 5xx. Cal compilar i instal·lar l'actual.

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

- 0 morts del renderitzador i 0 processos morts per falta de memòria.
- `MemAvailable` mínim ≥ 100 MB (el marc té 1 GB de RAM) i PSS sense tendència creixent.
- Les captures mostren la pàgina sencera i amb dades actuals.

Amb el WebView 156, les proves de novembre de 2026 amb altres dashboards (fins a 8 h) no van tenir cap mort: `MemAvailable` mínim de 323 MB i PSS màxim de 318 MB. Amb Home Assistant, la primera prova de 2 h és en marxa.
