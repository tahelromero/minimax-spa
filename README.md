# minimax-spa

**Port no oficial de [MiniMax Code](https://agent.minimax.io) a Linux, con la interfaz en español (castellano) y un repositorio APT firmado** para instalarlo con `apt install`.

> [!CAUTION]
> ### Aviso legal
>
> - **Este proyecto no tiene ninguna relación con MiniMax.** No está afiliado, respaldado, patrocinado ni aprobado por MiniMax ni por ninguna de sus empresas o socios.
> - Es una **contribución de la comunidad** al proyecto MiniMax Code, hecha por quienes lo usan, para quienes lo usan.
> - **El software se ofrece "tal cual"**, sin garantia de ningun tipo, expresa o implicita, y sin garantia de que sirva para un proposito determinado.
> - **Exoneración de responsabilidad**: los mantenedores y los colaboradores de este repositorio no responden por ningún daño directo o indirecto derivado de la instalación, el uso o la modificación del software, ni por la pérdida de datos o de la cuenta.
> - Cada usuario es responsable de leer y aceptar los **términos de uso de MiniMax** aplicables al software propietario que aquí se empaqueta.
> - **MiniMax Code es © MiniMax** y es software propietario: este repositorio publica únicamente las *herramientas* de empaquetado (MIT). Ver [`NOTICE.md`](NOTICE.md).

Antes de instalar, ten en cuenta que esto es una contribucion de la comunidad: el proyecto se publica tal cual, sin garantia, y bajo la responsabilidad de quien decide usarlo.

<p align="center">
  <a href="https://github.com/tahelromero/minimax-spa/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/tahelromero/minimax-spa?style=social"></a>
  <a href="https://github.com/tahelromero/minimax-spa/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/tahelromero/minimax-spa"></a>
</p>

> [!TIP]
> **Si te sirve, danos una estrella.** El proyecto es nuevo y la visibilidad
> llega por las estrellas de GitHub: es la unica forma de que alguien que
> busca "MiniMax Code para Linux" lo encuentre. Un *star* no cuesta nada y
> ayuda mas que cualquier recomendacion.

- **Port a Linux**: el payload oficial (Electron + `app.asar`) se reutiliza tal cual bajo el runtime de Electron para Linux; los addons nativos se recompilan y **se verifican** antes de publicar.
- **Interfaz en español**: el port siembra el idioma del sistema y la app arranca en castellano.
- **Publicación por plataforma**: cada release trae el instalador de cada formato (`.deb` para Debian/Ubuntu, `.rpm` para Fedora/RHEL) más el **repositorio APT firmado**, servido desde un release rodante (`apt`).
- **Seguimiento de upstream**: el CI revisa cada 6 h si MiniMax publicó una versión nueva y reconstruye solo si corresponde.

## Estado del port

| Aspecto | Estado |
| --- | --- |
| Linux x86_64 (Debian/Ubuntu/Fedora) | ✅ `.deb` y `.rpm` |
| Español (castellano) | ✅ catálogo `es` incluido y seleccionado por defecto |
| ARM64 / aarch64 | ❌ el payload oficial no lo provee |
| Computer Use | ❌ el upstream lo restringe a `darwin/win32` |
| Auto-updater de la app | ❌ en Linux las actualizaciones llegan por APT |
| Sesiones, skills, plugins, memoria | ✅ compartidos con el CLI (`~/.minimax`) |

## Instalación

### 1. APT (repositorio firmado) — recomendado

```bash
# Clave pública del repositorio
curl -fsSL https://github.com/tahelromero/minimax-spa/releases/download/apt/minimax-code-archive-keyring.asc \
  | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null

# Fuente del repositorio (repositorio plano: el indice y los .deb estan juntos)
echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://github.com/tahelromero/minimax-spa/releases/download/apt/ ./' \
  | sudo tee /etc/apt/sources.list.d/minimax-code.list

# Instalar
sudo apt update
sudo apt install minimax-code
```

> El repositorio vive en el release rodante [`apt`](https://github.com/tahelromero/minimax-spa/releases/tag/apt),
> en **formato plano**: el índice (`Packages`, `Release`, `InRelease`) y los paquetes
> (`.deb`, `.rpm`) están en el mismo directorio, que es una URL estable. Es la
> única forma de servir un repositorio apt desde GitHub: una rama de git no
> admite archivos de más de 100 MB y el `.deb` pesa unos 330 MB.

La versión que publica este repo es `3.1.31-1+local1`, que ordena **por encima** de la del paquete comunitario (`3.1.31-1`): `apt install` lo reemplaza sin desinstalar nada.

### 2. `.deb` directo (Debian, Ubuntu, Mint, Pop!_OS)

Descarga el `.deb` desde la sección [Releases](#releases) y:

```bash
sha256sum --ignore-missing -c checksums_minimax-code_3.1.31_amd64.txt
sudo apt install ./minimax-code_3.1.31_amd64.deb
```

### 3. `.rpm` directo (Fedora, RHEL, openSUSE)

```bash
sudo dnf install ./minimax-code-3.1.31.x86_64.rpm
```

En otras distribuciones con `rpm` los nombres de las librerías difieren: instala con `--nodeps` y assure las equivalentes (GTK3, NSS, ALSA, libXScrnSaver, libXtst, libsecret, at-spi2, mesa-libgbm).

### 4. Homebrew (Linuxbrew)

Este repo incluye un *cask* para Homebrew:

```bash
brew install --cask tahelromero/minimax-spa/minimax-code
```

Equivale a `apt install` del `.deb`; el cask vive en [`Casks/minimax-code.rb`](Casks/minimax-code.rb) y apunta al `.deb` del release publicado.

### 5. Solo el CLI open source (sin GUI)

El terminal de `mcode` es open source (MIT) y va por separado:

```bash
curl -fsSL https://filecdn.minimax.chat/public/install.sh | bash
```

## Releases

Cada versión publicada genera un release con un instalador por plataforma:

| Artefacto | Plataforma |
| --- | --- |
| `minimax-code_<versión>_amd64.deb` | Debian, Ubuntu, Mint, Pop!_OS y derivados |
| `minimax-code-<versión>.x86_64.rpm` | Fedora, RHEL, openSUSE |
| `checksums_minimax-code_<versión>_amd64.txt` | sums SHA-256 de verificación |

Además hay un release rodante, [`apt`](https://github.com/tahelromero/minimax-spa/releases/tag/apt), que **es** el repositorio APT: índice firmado y pool en el mismo directorio. El CI lo regenera y lo republica en cada versión nueva.

**Seguimiento de actualizaciones**: `.github/workflows/build.yml` consulta el manifiesto oficial cada 6 horas; si hay una versión nueva, reconstruye y publica el release. La clave de firma se inyecta como secreto `APT_SIGNING_KEY` del repositorio.

## Compilar desde el código

Requisitos: `curl`, 7-Zip ≥ 24.01 (`7zz` o `7z`), `perl`, `python3`, `node`/`npm`, `g++`, `make`, `go` (opcional, para el cliente *session-transfer*) y `nfpm`.

```bash
git clone https://github.com/tahelromero/minimax-spa.git && cd minimax-spa

./scripts/build.sh                 # última versión publicada
./scripts/build.sh 3.1.31          # versión concreta

export GNUPGHOME="$PWD/.gnupg"
./scripts/apt-repo.sh --out apt-repo --sign-key <FINGERPRINT>

GITHUB_TOKEN=... ./scripts/publish-github.sh --repo minimax-spa
```

## Corrección del bug de `better-sqlite3`

El pipeline comunitario instala `better-sqlite3` con
`npm_config_runtime=electron npm_config_target=<versión>`, confiando en que
`prebuild-install` resuelva el binario. Cuando esa resolución falla, `npm install`
**igual termina con código 0** y el módulo se publica **sin binario compilado**:
la app arranca y muere después con

```
utility_runtime_initialization failed: ... Could not locate the bindings file. Tried: |
 -> .../better-sqlite3/build/Release/better_sqlite3.node
```

`scripts/native-fix.sh` lo corrige: consulta el ABI oficial de Electron en
`releases.electronjs.org`, instala el prebuild exacto
(`better-sqlite3-vX.Y.Z-electron-v<ABI>-linux-x64.tar.gz`) en la ruta que el
runtime busca y **aborta la compilación** si algún addon crítico sigue faltando.
Un release publicado nunca lleva la app rota.

## Idiomas

La app trae traducciones de `en`, `es`, `zh-Hans`, `ru`, `de`, `pt-BR`,
`fr`, `it`, `ja`, `ko`, `pl` y `tr`. La interfaz se resuelve en este orden:
preferencia de la cuenta → `config.language` del cliente → locale del sistema.

Este port siembra `config.language` con el locale del sistema en el primer
arranque, de modo que una instalación en español ya arranca en español:

```bash
# ~/.config/MiniMax/minimax-agent-config.json
{"config": {"language": "es"}}
```

También se puede cambiar en *Ajustes → Idioma*.

## Estructura

```
scripts/build.sh            Construye .deb/.rpm desde el .dmg oficial
scripts/native-fix.sh        Instala y verifica los addons nativos (fix de sqlite)
scripts/apt-repo.sh          Genera el repo APT con InRelease firmado
scripts/publish-github.sh    Crea el repo en GitHub y publica el APT rodante
scripts/publish.sh           Publica por rsync/ssh a un servidor propio
packaging/                  Plantillas nfpm, .desktop, wrapper y scripts dpkg
Casks/                      Cask de Homebrew
vendor/                     Scripts del proyecto comunitario (MIT), con atribución
docs/HOSTING.md             Opciones de hosting del repositorio APT
```

## Contribuir

**Cualquiera puede contribuir y mejorarlo.** No hace falta invitación, ni cuenta,
ni empresa asociada, ni permiso previo: el repositorio es público y todas las
issues y pull requests están abiertas.

La **moderación la hacemos nosotros**, los mantenedores del repositorio:

- Revisamos los pull requests y respondemos a las issues.
- Aceptamos contribuciones de cualquier origen mientras que respeten el alcance
  del proyecto (herramientas de empaquetado, sin código propietario de
  MiniMax).
- Cerramos o rechazamos propuestas con una explicación clara cuando no encajan
  en el proyecto, no cuando simplemente discrepamos.
- Si alguien quiere asumir parte de la moderación, basta con decirlo en un
  issue: a medida que el proyecto crece, mas manos hacen falta.

Gracias a cada persona que mande un parche.

- [Guía de contribución](CONTRIBUTING.md)
- [Código de conducta](CODE_OF_CONDUCT.md)
- [Plantilla de pull request](.github/PULL_REQUEST_TEMPLATE.md) y plantillas de issue

## Donaciones

El mantenimiento de este proyecto (reconstruir los paquetes cuando MiniMax
publica una version nueva, CI, mirror del repositorio APT y tiempo de
desarrollo) se puede sostener con una aportacion:

| Via | Detalle |
| --- | --- |
| PayPal | [paypal.me/tahelromero](https://paypal.me/tahelromero) |
| USDT | BEP20 (BNB Smart Chain): `0x4a8276c25aa93917cac758ec9d199166ab12ce88` |

**Que financian**: el tiempo de desarrollo y la infraestructura (CI y espejo
del repositorio APT). **No** financian la licencia de MiniMax Code, que es
software propietario de MiniMax y se distribuye bajo sus propios terminos.
Aqui **no se vende ni se cobra** por el software de MiniMax: el repositorio
publica solo herramientas (MIT) y los binarios se construyen desde el build
oficial.

**Riesgos que conviene conocer antes de aceptar dinero**

- **PayPal admite devoluciones** (*chargebacks*): si alguien paga y luego
  reclama, el importe puede volver a tu cuenta semanas despues. Para importes
  altos, considera confirmar la entrega o usar metodos sin devolucion.
- **USDT enviado a la direccion de un exchange** (por ejemplo la de Binance)
  puede quedar **congelado** por el propio exchange si el emisor abre una
  reclamacion o si sus controles antiblanqueo saltan. Es preferible recibir
  en una **wallet propia** (BEP20/BSC, comision casi nula) y moverlo despues por
  tu cuenta.
- **Binance P2P** para cobrar a terceros no esta contemplado en sus terminos
  en la mayoria de regiones, y usarla para cobrar a desconocidos puede
  terminar con la cuenta bloqueada. Si vas a cobrar por Binance, hazlo desde
  tu cuenta personal y con importes pequenos y espaziados.
- **La red importa**: la direccion de arriba es **BEP20 (BNB Smart Chain)**.
  USDT enviado por otra red (TRC20, ERC-20...) no llega a destino y se pierde
  sin remedio. Envia siempre una prueba pequena antes de mover importes
  grandes, y avisa en este README si cambias de direccion o de exchange.
- **Declara los ingresos** en Venezuela segun corresponda y consulta con un
  contador: las donaciones declaran ingresos y, segun el caso, pueden tributar.
  Si esto va en serio, conviene hablarlo con un contador antes de empezar
  a recibir importes.
- Si prefieres **no exponer tu direccion**, usa un enlace de donate propio
  (por ejemplo `paypal.me/tahelromero`) y no publiques billeteras personales
  en issues.

## Autor

**Tahel Romero Casanova** — <tahel.romero@gmail.com>

## Créditos

- [MiniMax-AI/minimax-code](https://github.com/MiniMax-AI/minimax-code) — el runtime open source (TUI, CLI, SDKs, ACP) sobre el que corre la app.
- [unfallenwill/minimax-code-linux](https://github.com/unfallenwill/minimax-code-linux) — el proyecto comunitario que inició la conversión a Linux; este repo la automatiza, la corrige, la internacionaliza y la publica vía APT.

## Verificado en esta máquina

Prueba completa ejecutada sobre **Ubuntu 26.04.1 LTS x86_64**:

```bash
apt-get update                                     # InRelease firmado aceptado, sin errores
apt-cache policy minimax-code                     # candidato: 0:3.1.31-1+local1 (nuestro repo)
apt-get install minimax-code                      # 3.1.31-1 -> 3.1.31-1+local1, 344 MB descargados
```

La app instalada por `apt` arranca y completa el arranque del runtime local
(`[UtilityRuntime] ready`, etapa `sqlite-ready`), sin el error de bindings de
`better-sqlite3`.

Verificado en esta máquina: la instalación con `apt` desde el release
rodante `apt` (firma del índice comprobada con un keyring limpio) y el
arranque de la app con el runtime local en estado `sqlite-ready`.

Pendiente de verificar en otro entorno (no disponible aquí): el *cask* de
Homebrew sobre Linuxbrew y la ejecución del CI en GitHub.

## Licencia

Herramientas de empaquetado: **MIT** ([`LICENSE`](LICENSE)).
Aplicación empaquetada: **propiedad de MiniMax**, sin licencia abierta (`NOTICE.md`).
