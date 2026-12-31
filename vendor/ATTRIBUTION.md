# Atribución del código vendorizado

Los scripts de este directorio provienen del proyecto comunitario
[`unfallenwill/minimax-code-linux`](https://github.com/unfallenwill/minimax-code-linux)
(licencia **MIT**, ver `LICENSE` en este directorio) y se usan como base del
pipeline de este repositorio.

## Qué se conserva sin modificar

| Ruta | Uso |
| --- | --- |
| `install.sh` | extrae el payload del `.dmg` oficial y aplica los parches de adaptación a Linux |
| `launcher/` | plantilla del lanzador `start.sh` que se instala en el payload |
| `native/` | fuentes del cliente `session-transfer` (se compila con Go) |
| `scripts/lib_*.sh` | utilidades (extracción, natives, auditoría, common) |
| `packaging/resolve-version.sh` | resuelve la versión publicada y la URL del `.dmg` |
| `packaging/icons/` | iconos hicolor del lanzador |

## Qué se sustituye

- `packaging/templates/*` → plantillas propias en `../packaging/`
  (se añade el siembra de idioma en el wrapper y la descripción del paquete).
- `packaging/build.sh` → no se usa: el orquestador es `../scripts/build.sh`.

## Diferencias introducidas en este repositorio

1. **Edición global (overseas)**: se resuelve el `.dmg` con
   `MMX_REGION=overseas`, de modo que el payload apunta a
   `code.minimax.io` / `account.minimax.io` y usa `app_id`
   `com.minimax.agent`. El pipeline comunitario usa por defecto la edición de
   Mainland China (`code.minimax.cn`), que exige WeChat o un teléfono chino.

2. **Verificación de addons nativos**: `../scripts/native-fix.sh` consulta el
   ABI oficial de Electron en `releases.electronjs.org`, instala el prebuild
   correcto de `better-sqlite3` (`electron-v<ABI>-linux-x64`) y **aborta la
   compilación** si algún addon crítico falta. El pipeline comunitario publica
   paquetes que arrancan y mueren después con
   `Could not locate the bindings file`.

3. **`TMPDIR` en disco real**: el `install.sh` upstream extrae el `.dmg` con
   `mktemp -d`, que cae en `/tmp`. Con `/tmp` como tmpfs pequeño la
   extracción falla con `errno=122` (cuota de disco) y la versión de Electron
   deja de detectarse.

4. **Publicación APT**: `../scripts/apt-repo.sh` genera un repositorio APT
   firmado (`InRelease`, `Release.gpg` y keyring) y `../scripts/publish.sh`
   lo publica por rsync/ssh.

## Licencia

El código de este directorio mantiene la licencia **MIT** del proyecto de
origen. La aplicación que estos scripts empaquetan es software propietario de
MiniMax y **no** está cubierta por esa licencia; ver `../NOTICE.md`.
