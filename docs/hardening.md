# Hardening reversible

Només canvis que es desfan per ADB: no es toquen particions, ni Device Owner, ni res per fastboot/FEL.

```bash
scripts/harden.sh snapshot          # desa l'estat actual a diagnostics/ (només lectura); feu-ho abans de cada sessió
scripts/harden.sh status            # estat dels paquets
scripts/harden.sh apply example     # desactiva com.example
scripts/harden.sh apply uhale       # desactiva Uhale; exigeix el kiosk activat com a HOME
scripts/harden.sh revert <pas>      # torna a activar el paquet
```

## Canvis

| Canvi | Per què | Desfer |
|---|---|---|
| Desactivar `com.example` | App de test de fàbrica que pot enviar dades | `scripts/harden.sh revert example` |
| Desactivar Uhale (`com.zeasn.frame`) | Launcher de fàbrica que envia dades. Aplicat des del 2026-11-08, amb el kiosk com a HOME | `scripts/harden.sh revert uhale` |
| WebView 156 | [kiosk.md](kiosk.md#webview) | `scripts/webview.sh revert` |
| Animació d'arrencada negra | Treu la d'Uhale sense tocar `/system`: `scripts/bootanimation.sh install` desa un zip a `/data/local/` | `scripts/bootanimation.sh remove` |
| Zona horària `Europe/Madrid` | De fàbrica és `Europe/Amsterdam` | `adb shell cmd alarm set-timezone Europe/Amsterdam` |

`apply` i `revert` demanen confirmació (o `-y`). Cada canvi s'afegeix a `frames/xoro/changes.jsonl` (ignorat per git) amb l'ordre per desfer-lo.

## Lliçons

- **No reinicieu just després d'un canvi de paquets.** Android l'escriu a `package-restrictions.xml` amb retard i es pot perdre. L'script espera uns 25 s i surt amb error si no el veu desat.
- **No desactiveu Uhale sense el kiosk com a HOME.** Sense cap HOME amb finestra pròpia, el tàctil no respon i l'animació d'arrencada no s'acaba mai. Tampoc injecteu tocs en aquest estat: cadascun genera un ANR.
- **Els eixos del tàctil són correctes:** Android ja converteix el panell (1200×1920) a la pantalla (1920×1200). Per mesurar-lo: `adb shell getevent -l /dev/input/event3` i `dumpsys input`; `pointer_location` no dibuixa res.
- **El kiosk tanca l'animació d'arrencada** amb `setprop sys.bootanim.exit 1`, que només funciona perquè SELinux és `Permissive`.
- **Un factory reset** esborra el kiosk, el WebView nou i l'animació negra.
- **Rellotge:** es conserva en alguns reinicis, però ha tornat al gener de 2026 altres vegades. No s'ha provat amb un tall de corrent. Per ajustar-lo: `adb shell "cmd alarm set-time $(date +%s%3N)"`.
- ADB per USB és root i no demana autorització.

## Pendent

- **Wi-Fi sense internet:** [homeassistant.md](homeassistant.md#3-wi-fi-sense-internet-pendent). `svc wifi disable` no sobreviu a un reinici: si hi ha una xarxa desada, el marc s'hi torna a connectar. Bloquegeu internet al router abans de desar-ne cap.
- **`su` setuid** a `/system/xbin/su`: qualsevol app pot ser root. Treure'l vol escriure a `/system`.
