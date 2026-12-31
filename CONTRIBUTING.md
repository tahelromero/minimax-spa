# Cómo contribuir

Gracias por querer mejorar el port. Este repositorio contiene **solo las
herramientas de empaquetado** (licencia MIT); la aplicación que empaqueta es
software propietario de MiniMax y no se modifica aquí.

## Qué sí se acepta

- Correcciones del pipeline (extracción, parches, addons nativos).
- Soporte para nuevas distribuciones, versiones de Electron o arquitecturas.
- Mejoras del repositorio APT: firma, metadatos, compression, índices.
- Documentación, traducciones y ejemplos de instalación.
- Tests y scripts de regresión (el proyecto tiene `vendor/tests/`).

## Qué no se acepta

- Código, payloads o binarios proprietary de MiniMax.
- Binarios compilados commiteados al repositorio (los `.deb`/`.rpm` se
  construyen en el CI y se publican como releases).
- Claves privadas de firma (`.gnupg/` está en `.gitignore`).
- Uso de la marca "MiniMax" de forma que sugiera afiliación oficial.

Si tu Contributions toca el payload, el cambio debe ser **una patch sobre el
paquete oficial**, reproducible desde `scripts/build.sh`, nunca una copia de
los archivos proprietary.

## Moderación

**Este proyecto es abierto a la contribución de cualquiera.** No se requiere
invitación, cuenta asociada ni empresa detrás de la propuesta.

Los mantenedores (hoy, Tahel Romero Casanova) moderamos el repositorio:

- Revisamos pull requests e issues y mantenemos el backlog legible.
- Aceptamos lo que respeta el alcance: herramientas de empaquetado, docs y
  tests, sin código propietario de MiniMax ni binarios commiteados.
- Rechazamos o cerramos con una explicación cuando una propuesta se sale del
  alcance, no cuando discrepamos de ella.
- Quien quiera ayudar a moderar puede decirlo en un issue y se le da acceso.

## Flujo

1. `fork` + rama desde `main`.
2. `./scripts/build.sh && ./scripts/apt-repo.sh --out apt-repo --sign-key <FPR>`
   — el build **falla** si falta un addon nativo crítico; es intencional.
3. Prueba la instalación en limpio:
   ```bash
   sudo apt install ./dist/*.deb
   minimax-code
   ```
4. Abre el PR con la plantilla (`.github/PULL_REQUEST_TEMPLATE.md`).

El CI reconstruye el paquete y publica el release `minimax-code-v<versión>`
solo si el job `build` termina en verde.

## Requisitos

`curl`, 7-Zip ≥ 24.01 (`7zz`/`7z`), `perl`, `python3`, `node`/`npm`,
`g++`, `make`, `nfpm`, y `go` (opcional, para el cliente
*session-transfer*).

> **Ojo con `/tmp`**: el build extrae el `.dmg` oficial (~900 MB) y el payload
> (>1 GB) en disco temporal. Si `/tmp` es un tmpfs pequeño, la extracción falla
> con `errno=122`. El pipeline fija `TMPDIR` al directorio del proyecto; si
> ejecutas partes a mano, exporta `TMPDIR` a una ruta en disco real.

## Firma del repositorio APT

La clave privada vive en `.gnupg/` (ignorada por git) y solo se exporta bajo
demanda:

```bash
./scripts/export-signing-key.sh          # .gnupg/secret.key.asc (0600)
./scripts/export-signing-key.sh --print  # blob base64 para el secreto de GitHub
```

Nunca commitees la clave ni la publiques en un issue.

## Código de conducta

Al participar aceptas el [Código de Conducta](CODE_OF_CONDUCT.md).
