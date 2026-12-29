# Home Dashboard

Dashboard familiar en un marc de fotos Android (Xoro CPF 10PF, Allwinner A133, Android 10). El marc mostra un dashboard de Home Assistant amb una app kiosk pròpia. Treballem des de WSL2.

El marc no surt mai a internet. Ara arriba a Home Assistant pel cable USB del PC; la connexió per Wi-Fi sense internet és pendent.

> **Regla: no es fa cap escriptura al dispositiu fins tenir un backup verificat.**
> `backups/`, `diagnostics/` i `frames/` són privats i ignorats per git.

## Ús diari

Amb el marc connectat a WSL ([docs/wsl-setup.md](docs/wsl-setup.md)):

```bash
scripts/ha-tunnel.sh      # túnel del marc a Home Assistant; es queda en primer pla
```

## Preparar un marc des de zero

1. [Configurar WSL i veure el marc per USB](docs/wsl-setup.md): `scripts/wsl-usb-check.sh`
2. Identificar-lo: `scripts/identify.sh`
3. Comprovar que en podem tornar: [docs/recovery.md](docs/recovery.md)
4. Fer el backup i verificar-lo: [docs/backup.md](docs/backup.md)
5. Instal·lar el kiosk i el WebView nou: [docs/kiosk.md](docs/kiosk.md)
6. Desactivar el programari de fàbrica: [docs/hardening.md](docs/hardening.md)
7. Connectar-lo a Home Assistant: [docs/homeassistant.md](docs/homeassistant.md)

## Mapa del repositori

- `kiosk/`: app Android mínima amb WebView, que fa de HOME del marc.
- `scripts/`: eines per parlar amb el marc per ADB. Totes tenen `--help`.
- `services/homeassistant/`: exemple del dashboard i plantilla per llistar entitats.
- `docs/`: les guies de dalt i dues fitxes del maquinari: [el nostre exemplar](docs/xoro-cpf10pf.md) i [la d'un altre projecte](docs/xoro-cpf10pf-reference.md), copiada sense canvis.

## Desenvolupament

`make check` fa el lint i els tests dels scripts, amb un adb fals que no toca cap dispositiu.
