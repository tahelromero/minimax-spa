# NOTICE

## Autoría y exoneración de responsabilidad

Las herramientas de este repositorio fueron creadas y son mantenidas por
**Tahel Romero Casanova** (<tahel.romero@gmail.com>), como contribución de la
comunidad al proyecto MiniMax Code.

Este proyecto **no está afiliado, respaldado, patrocinado ni aprobado por
MiniMax**. Es una contribución independiente de usuarios para usuarios.

El software se distribuye **"tal cual"**, sin garantía de ningún tipo. Los
mantenedores y los colaboradores **no responden** por ningún daño directo o
indirecto derivado del uso, la instalación o la modificación del software,
incluidos la pérdida de datos, la interruption del servicio o el acceso no
autorizado a cuentas. La responsabilidad recae enteramente en quien decide
instalarlo y usarlo.

Quien use este repositorio es responsable de leer y aceptar los términos de uso
de MiniMax para el software propietario que aquí se empaqueta.

## Software attribution

**MiniMax Code is © MiniMax.** All rights, title, and interest in and to the
MiniMax Code software — including the bundled Electron application, the agent
runtime, the browser extension, the model connectors and all associated assets —
remain the property of MiniMax.

This repository does **not** contain MiniMax source code. It contains:

1. Build and packaging tooling (MIT licensed, see `LICENSE`).
2. A vendored copy of the community packaging scripts from
   [`unfallenwill/minimax-code-linux`](https://github.com/unfallenwill/minimax-code-linux)
   (MIT licensed, see `vendor/`).

## What the build does

The build pipeline:

1. Downloads an **official, unmodified** MiniMax Code macOS `.dmg` (overseas
   edition) from MiniMax's own CDN.
2. Extracts the cross-platform payload (`app.asar` plus the bundled runtime
   resources), which is architecture-independent JavaScript and WebAssembly.
3. Pairs that payload with an **official, unmodified** Linux Electron runtime
   of the matching version.
4. Rebuilds the native Node addons for Linux from upstream sources.
5. Wraps the result in `.deb` / `.rpm` packages and publishes them through an
   APT repository.

No MiniMax source code is modified beyond what is strictly required to run on
Linux (e.g. replacing macOS-only native binaries with their Linux equivalents).

## Unofficial

This project is **not affiliated with, endorsed by, or sponsored by MiniMax**.
It is an independent community effort.

## Trademarks

"MiniMax", "MiniMax Code", "Mavis" and the Mavis/MiniMax logos are trademarks
of MiniMax, used here for identification only. All other marks are the property
of their respective owners.

## Distribution

Redistributing the packaged application is a decision that belongs to whoever
operates the APT repository. Before publishing, make sure that:

- the repository is **not** presented as official or endorsed by MiniMax;
- the `NOTICE.md` and `LICENSE` files accompany any redistribution;
- users are pointed at MiniMax's own terms of use for the application itself;
- you accept the risk that the upstream build may change or stop being
  published.

If you are not comfortable with any of the above, do not publish the binaries:
the tooling in this repository is useful on its own for building packages for
your own machines.
