# Publicar el repositorio APT

El repositorio generado por `scripts/apt-repo.sh` es estático: sirve por
HTTP(S) o `file://`. Opciones, de más simple a más elaborated.

## 1. GitHub Pages (recomendado)

El CI ([`.github/workflows/build.yml`](../.github/workflows/build.yml)) ya
publica el repositorio en la rama `gh-pages` mediante
`peaceiris/actions-gh-pages`. Queda servido en:

```text
https://<usuario>.github.io/minimax-code-linux/
```

En el cliente:

```bash
curl -fsSL https://<usuario>.github.io/minimax-code-linux/keys/minimax-code-archive-keyring.asc \
  | sudo tee /etc/apt/keyrings/minimax-code-archive-keyring.asc >/dev/null

echo 'deb [signed-by=/etc/apt/keyrings/minimax-code-archive-keyring.asc] https://<usuario>.github.io/minimax-code-linux stable main' \
  | sudo tee /etc/apt/sources.list.d/minimax-code.list

sudo apt update && sudo apt install minimax-code
```

Requisitos: que `apt` confíe en HTTPS (ya viene por defecto) y que el
repositorio se serves con el prefijo correcto — si publicas en
`<usuario>.github.io/<repo>/`, la URL del repo debe incluir `<repo>`.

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
