# Publicar el repositorio APT

El repositorio generado por `scripts/apt-repo.sh` es estático: sirve por
HTTP(S) o `file://`. Opciones, de más simple a más elaborated.

## 1. Release rodante de GitHub (recomendado)

El CI ([`.github/workflows/build.yml`](../.github/workflows/build.yml)) publica
el repositorio APT plano como assets del release rodante `apt`. El directorio
de descarga de un release de GitHub es un prefijo URL estable en el que
conviven el índice firmado y los paquetes:

```text
https://github.com/<usuario>/<repo>/releases/download/apt/
```

En el cliente:

```bash
curl -fsSL https://github.com/<usuario>/<repo>/releases/download/apt/minimax-code-archive-keyring.asc \
  | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null

echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://github.com/<usuario>/<repo>/releases/download/apt/ ./' \
  | sudo tee /etc/apt/sources.list.d/minimax-code.list

sudo apt update && sudo apt install minimax-code
```

El `./` final es obligatorio: `apt` resuelve los `Filename:` del índice de
forma relativa a la raíz del repositorio y no admite URLs absolutas en ese
campo.

### Por qué no una rama de git

Una rama de GitHub no puede alojar el `.deb` (343 MB): git en GitHub bloquea
los archivos de más de 100 MB. El directorio de descarga de un release sí
admite archivos de hasta 2 GB y su URL no cambia al republicar el release, que
es justo lo que necesita un repositorio APT plano.

El layout estándar `dists/<dist>/...` sigue generándose en `apt-repo/` para
quien quiera servirlo desde su propio servidor (opción 2), donde no hay
límite de tamaño por archivo.

## 2. Servidor propio (rsync/ssh)

```bash
./scripts/publish.sh --repo apt-repo --host usuario@servidor --path /srv/apt
```

El servidor debe servir `/srv/apt` por HTTPS (nginx) y las URLs de la clave y
del repo deben apuntar al mismo host.

## 3. Red local / pruebas

Un repositorio en `file://` funciona sin servidor:

```bash
echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] file:///home/<usuario>/minimax-code-linux/apt-repo stable main' \
  | sudo tee /etc/apt/sources.list.d/minimax-code.list
```

## La clave de firma

- `scripts/apt-repo.sh` firma `InRelease` (clearsign) y `Release.gpg`
  (detached) con la clave indicada en `--sign-key`.
- La clave pública se exporta a `keys/minimax-code-archive-keyring.asc` y
  `.gpg` dentro del propio repositorio, para que el cliente pueda verificarlo.
- En CI la clave privada se inyecta como secreto del repositorio
  (`APT_SIGNING_KEY`, armored en base64). **Nunca** se sube al repositorio git.
- Para regenerar la clave local:

```bash
export GNUPGHOME="$PWD/.gnupg"
gpg --batch --quick-generate-key 'MiniMax Code Linux APT Archive <apt@tu-dominio>' rsa4096 sign never
gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}'
```

## Verificar la firma desde el cliente

```bash
gpg --verify /etc/apt/keyrings/minimax-code-archive-keyring.asc
apt-cache policy minimax-code
```
