# minimax-code-linux

Paquetes Linux no oficiales de **MiniMax Code** (el agente de programación de
escritorio de MiniMax) y un **repositorio APT firmado** para instalarlo con
`apt install`.

> [!IMPORTANT]
> Proyecto **no oficial**. MiniMax Code es © MiniMax y es software
> propietario. Este repositorio publica únicamente las *herramientas* de
> empaquetado (MIT). Lee [`NOTICE.md`](NOTICE.md) antes de redistribuir.

## Qué resuelve

La app de escritorio de MiniMax Code se publica oficialmente solo para macOS y
Windows. Como es una aplicación **Electron**, casi todo su contenido es
JavaScript agnóstico de plataforma, así que el payload se puede reutilizar tal
cual sobre el runtime de Electron para Linux.

Este repositorio automatiza esa conversión y además **verifica los addons
nativos**, que es donde fallan los empaquetados automáticos (ver
[Corrección del bug de `better-sqlite3`](#corrección-del-bug-de-better-sqlite3)).

## Instalación vía APT

```bash
# 1. Clave pública del repositorio
curl -fsSL https://<tu-host>/keys/minimax-code-archive-keyring.asc \
  | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null

# 2. Fuente del repositorio
echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://<tu-host> stable main' \
  | sudo tee /etc/apt/sources.list.d/minimax-code.list

# 3. Instalar
sudo apt update
sudo apt install minimax-code
```

La versión que publica este repo es `3.1.31-1+local1`, que ordena **por
encima** de la del paquete comunitario (`3.1.31-1`): `apt install` reemplaza
el paquete anterior sin necesidad de desinstalarlo.

## Compilar desde el código

Requisitos: `curl`, 7-Zip ≥ 24.01 (`7zz` o `7z`), `perl`, `python3`,
`node`/`npm`, `g++`, `make`, `nfpm`.

```bash
git clone <este-repo> && cd minimax-code-linux

# Construye .deb y .rpm desde el .dmg oficial
./scripts/build.sh                       # usa la última versión publicada
./scripts/build.sh 3.1.31                # fija la versión

# Genera el repositorio APT firmado
export GNUPGHOME="$PWD/.gnupg"
./scripts/apt-repo.sh --out apt-repo --sign-key <FINGERPRINT>

# Publica por rsync/ssh
./scripts/publish.sh --repo apt-repo --host user@host --path /srv/apt
```

## Corrección del bug de `better-sqlite3`

El pipeline comunitario instala `better-sqlite3` con
`npm_config_runtime=electron npm_config_target=<versión>`, confiando en que
`prebuild-install` resuelva el binario precompilado. Cuando esa resolución
falla, `npm install` **igual termina con código 0** y el módulo se publica
**sin binario compilado**. La app arranca y muere después con:

```
utility_runtime_initialization failed: Error: current_local_runtime_v2 migration_failed:
sqlite:runtime-state:open:Could not locate the bindings file. Tried: |
 -> .../node_modules/better-sqlite3/build/Release/better_sqlite3.node
```

`scripts/native-fix.sh` corrige esto: consulta el ABI oficial de Electron en
`releases.electronjs.org`, descarga el prebuild exacto
(`better-sqlite3-vX.Y.Z-electron-v<ABI>-linux-x64.tar.gz`), lo instala en la
ruta que el runtime busca y **aborta la compilación** si algún addon nativo
crítico sigue faltando. El paquete publicado nunca lleva la app rota.

## Idiomas

El payload trae traducciones para `en`, `es`, `zh-Hans`, `ru`, `de`,
`pt-BR`, `fr`, `it`, `ja`, `ko`, `pl` y `tr`. La app usa la configuración
`config.language` del cliente de escritorio:

```bash
# ~/.config/MiniMax/minimax-agent-config.json
{"config": {"language": "es"}}
```

El wrapper de este repo siembra ese archivo en el primer arranque usando el
locale del sistema, así que una instalación en español ya arranca en español.
También se puede cambiar en *Ajustes → Idioma*.

## Limitaciones conocidas

- Solo **x86_64** (ARM64/aarch64 no está soportado por el payload oficial).
- **Computer Use** no funciona en Linux: el código lo restringe a
  `darwin/win32` y el empaquetado no puede habilitarlo.
- Sin auto-updater propio: las actualizaciones llegan por APT.
- En GNOME hace falta la extensión *AppIndicator and KStatusNotifierItem Support*
  para el icono de bandeja.

## Estructura

```
scripts/build.sh       Construye .deb/.rpm desde el .dmg oficial
scripts/native-fix.sh   Instala y verifica los addons nativos (bug de sqlite)
scripts/apt-repo.sh     Genera el repo APT con InRelease firmado
scripts/publish.sh      Publica por rsync/ssh
packaging/              Plantillas nfpm, .desktop, wrapper y scripts dpkg
vendor/                 Scripts del proyecto comunitario (MIT), con atribución
```

## Autor

**Tahel Romero Casanova** — <tahel.romero@gmail.com>

## Créditos

- [MiniMax-AI/minimax-code](https://github.com/MiniMax-AI/minimax-code) — el
  runtime open source (TUI, CLI, SDKs, ACP) sobre el que corre la app.
- [unfallenwill/minimax-code-linux](https://github.com/unfallenwill/minimax-code-linux)
  — el proyecto comunitario que inició la conversión a Linux; este repo
  automatiza, corrige y publica vía APT.

## Licencia

Herramientas de empaquetado: **MIT** ([`LICENSE`](LICENSE)).
Aplicación empaquetada: **propiedad de MiniMax**, sin licencia abierta
(`NOTICE.md`).
