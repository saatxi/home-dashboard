# Home Assistant al marc

El kiosk obre directament un dashboard de Home Assistant (HA). No cal cap servidor propi: només HA i, durant el desenvolupament, un túnel USB pel PC.

| Fase | Camí | URL del kiosk | Estat |
|---|---|---|---|
| 1. Desenvolupament | USB, amb `scripts/ha-tunnel.sh` | `http://127.0.0.1:8123/marc-fotos` | funciona al marc (2026-12-29) |
| 2. Definitiu | Wi-Fi sense internet | `http://192.168.1.202/marc-fotos` | pendent |

HA escolta al **port 80** de `192.168.1.202`, no al 8123. Al marc fem servir la IP i no `homeassistant.local`.

## 1. Preparar Home Assistant

1. *Configuració → Persones → Usuaris*: usuari `marc-fotos`, **sense** permisos d'administrador i amb accés només des de la xarxa local.
2. *Configuració → Taulers*: dashboard nou des de zero, amb URL `marc-fotos`.
3. A l'editor del dashboard, *Editor de configuració en brut*: enganxeu-hi `services/homeassistant/marc-fotos.yaml`. Està ignorat per git perquè conté les entitats de casa: creeu-lo a partir de [marc-fotos.example.yaml](../services/homeassistant/marc-fotos.example.yaml). És una còpia; si editeu el dashboard des de HA, no s'actualitza sol.

Per saber quines entitats hi ha, enganxeu [entitats.jinja](../services/homeassistant/entitats.jinja) a *Eines per a desenvolupadors → Plantilla*.

El marc fa 1920×1200 a densitat 320: per a la pàgina són **960×600** píxels CSS.

## 2. Desenvolupament per USB

Amb el marc visible des de WSL ([wsl-setup.md](wsl-setup.md)):

```bash
scripts/ha-tunnel.sh      # es queda en primer pla; Ctrl+C el tanca
```

En un altre terminal:

```bash
adb shell am start -n local.homedashboard.kiosk/.MainActivity --es url "http://127.0.0.1:8123/marc-fotos"
adb logcat -s HomeDashboard chromium
```

Entreu un cop amb l'usuari `marc-fotos`, amb «Mantenir la sessió» marcat.

### Només el dashboard del marc

- **Mòdul [kiosk-mode](https://github.com/NemesisRE/kiosk-mode)** (v16.1.0, instal·lat des del Marketplace de HA): treu la capçalera i la barra lateral. Es configura a `kiosk_mode` → `user_settings` del dashboard i només s'aplica a l'usuari pel seu **nom visible** («Marc fotos android»), no pel nom d'accés: si el canvieu, torna a sortir la barra. Mireu-ne la compatibilitat abans d'actualitzar HA.
- **Perfil de l'usuari → Aspecte:** «Marc» és el panell per defecte i la resta d'elements de la barra lateral estan amagats. Va lligat al compte.
- **Perfil → Aquest navegador:** *Amaga sempre la barra lateral*. Es desa al dispositiu i es perd en canviar d'URL.

Això amaga la resta de HA, però no la bloqueja. Per entrar al perfil des del marc, obriu el dashboard amb `?disable_km` al final de la URL.

- `adb reverse` només admet ports del mateix PC: per això l'script hi afegeix un reenviador TCP (`scripts/tcp-forward.py`). No el canvieu per un proxy HTTP: HA rebutja `X-Forwarded-For` de proxies no declarats.
- El túnel va a uns 120 KB/s (mesurat el 2026-12-29). La primera càrrega és lenta; després hi ha la memòria cau.
- L'script refà el túnel si es perd, a diferència de l'`adb reverse` manual de [HomeScreens](homescreens.md).

## 3. Wi-Fi sense internet (pendent)

1. **Al router, abans de connectar el marc:** reserveu les IP de HA i del marc, i bloquegeu internet al marc per MAC. El marc només admet 2,4 GHz i no WPA3.
2. Connecteu-lo a mà: `adb shell am start -a android.settings.WIFI_SETTINGS`. Trieu la MAC del dispositiu, no l'aleatòria; si no, la regla del router no s'aplica.
3. Hora: sense internet no hi ha NTP. `adb shell settings put global ntp_server <IP local>`, o permeteu només UDP 123 al router.
4. Si Android deixa la xarxa perquè no té internet: `adb shell settings put global captive_portal_mode 0`.
5. Canvieu la URL del kiosk a la de la fase 2. És un altre origen: cal **tornar a fer login**.

Anoteu cada canvi a `frames/xoro/changes.jsonl` amb l'ordre per desfer-lo.

**Rellotge i sessió:** el frontend de HA calcula la caducitat de la sessió amb l'hora del marc, que després d'un tall de llum pot tornar a gener. Proveu-ho: login, esperar més de 30 min, treure el corrent i engegar. Si demana login un altre cop i l'hora no es pot arreglar, l'alternativa és `trusted_networks` a `configuration.yaml`.

## 4. Tornar a HomeScreens

```bash
docker compose -f services/homescreens/compose.yaml up -d
adb reverse tcp:3000 tcp:3000
adb shell am start -n local.homedashboard.kiosk/.MainActivity --es url "http://127.0.0.1:3000/display"
```
