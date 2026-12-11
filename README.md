# «Dockerizar» una web estática y publicarla en Docker Hub

- **Módulo:** Implantación de Aplicaciones Web (Curso 2026/2027)
- **Repositorio de GitHub:** https://github.com/aelm819/practica-3.4-daw-26-27
- **Imagen en Docker Hub:** https://hub.docker.com/r/aelm819/nginx-2048
- **URL de despliegue (AWS EC2):** http://184.195.65.11

---

## 1. Objetivo de la práctica

El objetivo de esta práctica es crear un archivo `Dockerfile` para generar una imagen Docker basada en la última versión de Ubuntu que ejecute el servidor web **Nginx** sirviendo la aplicación web estática [2048](https://github.com/josejuansanchez/2048). Posteriormente, se publica la imagen en **Docker Hub** (tanto de forma manual como automatizada mediante **GitHub Actions**) y se despliega en una instancia de **Amazon EC2** utilizando **Docker Compose**.

---

## 2. Estructura del repositorio

```text
practica-3.4-daw-26-27/
├── .github/
│   └── workflows/
│       └── publish-to-docker-hub.yml
├── Dockerfile
├── compose.yaml
└── README.md
```

---

## 3. Creación del archivo `Dockerfile`

Se ha creado el archivo `Dockerfile` cumpliendo todos los requisitos indicados:

1. **Imagen base:** última versión de Ubuntu (`ubuntu:latest`).
2. **Instalación de software:** se instalan `nginx`, `git` y `ca-certificates` para poder clonar el repositorio de GitHub por HTTPS y servir la aplicación web. Se limpia la caché de `apt` para reducir el tamaño final de la imagen.
3. **Clonado de la aplicación web estática:** se elimina el contenido inicial de `/var/www/html` (directorio raíz por defecto de Nginx en Ubuntu) y se clona el repositorio `https://github.com/josejuansanchez/2048.git` directamente en `/var/www/html`, eliminando después el directorio `.git` para no exponer metadatos del repositorio.
4. **Puerto expuesto:** puerto `80`.
5. **Comando de arranque:** `CMD ["nginx", "-g", "daemon off;"]` para mantener Nginx en primer plano dentro del contenedor.

Contenido de `Dockerfile`:

```dockerfile
# Imagen base: última versión de Ubuntu
FROM ubuntu:latest

# Evitar solicitudes interactivas durante la instalación de paquetes
ENV DEBIAN_FRONTEND=noninteractive

# Instalación de Nginx, Git y certificados CA para clonar por HTTPS
RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx git ca-certificates && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Clonar el repositorio de la aplicación web estática 2048 en /var/www/html/
RUN rm -rf /var/www/html && \
    git clone https://github.com/josejuansanchez/2048.git /var/www/html && \
    rm -rf /var/www/html/.git

# Puerto expuesto por Nginx
EXPOSE 80

# Comando de inicio del contenedor
CMD ["nginx", "-g", "daemon off;"]
```

---

## 4. Construcción y etiquetado de la imagen Docker

### 4.1. Construcción de la imagen

Desde el directorio del proyecto, se construye la imagen con el nombre `nginx-2048`:

```bash
docker build -t nginx-2048 .
```

### 4.2. Etiquetado para Docker Hub

Para poder publicar la imagen en Docker Hub bajo el usuario `aelm819`, se añaden las etiquetas `1.0` y `latest`:

```bash
docker tag nginx-2048 aelm819/nginx-2048:1.0
docker tag nginx-2048 aelm819/nginx-2048:latest
```

### 4.3. Comprobación de las imágenes generadas

```bash
docker images
```

Salida obtenida (filtrada para `nginx-2048`):

```text
IMAGE                       ID             DISK USAGE   CONTENT SIZE
aelm819/nginx-2048:1.0      6578efa04096   310MB        77.3MB
aelm819/nginx-2048:latest   6578efa04096   310MB        77.3MB
nginx-2048:latest           6578efa04096   310MB        77.3MB
```

---

## 5. Publicación de la imagen en Docker Hub

En primer lugar se inicia sesión en Docker Hub (utilizando el nombre de usuario y un *Personal Access Token* creado desde **Account Settings → Security**):

```bash
docker login
```

A continuación se publican ambas etiquetas en Docker Hub:

```bash
docker push aelm819/nginx-2048:1.0
docker push aelm819/nginx-2048:latest
```

Salida resumida de la publicación:

```text
The push refers to repository [docker.io/aelm819/nginx-2048]
1.0: digest: sha256:6578efa040962fc83bbe35f7f7ac76914e06dc271e775d9a96b8f33cdf802941 size: 856
latest: digest: sha256:6578efa040962fc83bbe35f7f7ac76914e06dc271e775d9a96b8f33cdf802941 size: 856
```

La imagen queda disponible públicamente en https://hub.docker.com/r/aelm819/nginx-2048.

---

## 6. Publicación automática en Docker Hub con GitHub Actions

Para automatizar la construcción y publicación de la imagen cada vez que se realiza un `push` a la rama `main`, se crea una etiqueta semántica (`v*.*.*`) o se lanza manualmente (`workflow_dispatch`), se ha configurado el workflow `.github/workflows/publish-to-docker-hub.yml`:

```yaml
name: Publish image to Docker Hub

on:
  push:
    branches: [ "main" ]
    tags: [ 'v*.*.*' ]
  workflow_dispatch:

env:
  REGISTRY: docker.io
  IMAGE_NAME: nginx-2048
  IMAGE_TAG: latest

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@f95db51fddba0c2d1ec667646a06c2ce06100226 # v3.0.0

      - name: Log into registry ${{ env.REGISTRY }}
        uses: docker/login-action@343f7c4344506bcbf9b4de18042ae17996df046d # v3.0.0
        with:
          registry: ${{ env.REGISTRY }}
          username: ${{ secrets.DOCKERHUB_USERNAME }}
          password: ${{ secrets.DOCKERHUB_TOKEN }}

      - name: Debug
        run: |
          echo "github.repository: ${{ github.repository }}"
          echo "env.REGISTRY: ${{ env.REGISTRY }}"
          echo "github.sha: ${{ github.sha }}"
          echo "env.IMAGE_NAME: ${{ env.IMAGE_NAME }}"

      - name: Build and push Docker image
        id: build-and-push
        uses: docker/build-push-action@0565240e2d4ab88bba5387d719585280857ece09 # v5.0.0
        with:
          context: .
          push: ${{ github.event_name != 'pull_request' }}
          tags: ${{ env.REGISTRY }}/${{ secrets.DOCKERHUB_USERNAME }}/${{ env.IMAGE_NAME }}:${{ env.IMAGE_TAG }}
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

### Configuración de *Secrets* en GitHub

Para que el flujo de trabajo pueda autenticarse contra Docker Hub, es necesario definir los siguientes secretos en el repositorio de GitHub (**Settings → Secrets and variables → Actions → New repository secret**):

| Secret | Descripción |
| :--- | :--- |
| `DOCKERHUB_USERNAME` | Nombre de usuario en Docker Hub (`aelm819`). |
| `DOCKERHUB_TOKEN` | Token de acceso generado en la sección **Security** de Docker Hub con permisos de lectura y escritura. |

---

## 7. Despliegue de la aplicación web en AWS EC2 con Docker Compose

### 7.1. Entorno de despliegue

El despliegue se ha realizado en una instancia **Amazon EC2** con Ubuntu, con el puerto `80` (HTTP) permitido en el grupo de seguridad y con las siguientes versiones instaladas:

- **Docker:** `29.9.3`
- **Docker Compose:** `v5.7.1`
- **Dirección IP pública:** `184.195.65.11`

### 7.2. Archivo `compose.yaml`

Se ha creado el archivo `compose.yaml` cumpliendo los requisitos establecidos:

- Utiliza directamente la imagen publicada en Docker Hub con etiqueta explícita (`aelm819/nginx-2048:1.0`), sin utilizar `build`.
- Mapea el puerto `80` del contenedor con el puerto `80` de la máquina virtual (`80:80`).
- Define la política de reinicio `restart: always` para asegurar la disponibilidad ante detenciones inesperadas.

```yaml
services:
  web:
    image: aelm819/nginx-2048:1.0
    ports:
      - 80:80
    restart: always
```

### 7.3. Puesta en marcha

Desde el directorio donde se encuentra `compose.yaml`, se descarga la imagen desde Docker Hub y se inicia el servicio en segundo plano:

```bash
docker compose pull
docker compose up -d
```

---

## 8. Verificación del despliegue

### 8.1. Estado del contenedor

```bash
docker compose ps
```

Salida obtenida:

```text
NAME                          IMAGE                    COMMAND                  SERVICE   CREATED         STATUS         PORTS
practica-34-daw-26-27-web-1   aelm819/nginx-2048:1.0   "nginx -g 'daemon of…"   web       2 seconds ago   Up 2 seconds   0.0.0.0:80->80/tcp, [::]:80->80/tcp
```

### 8.2. Comprobación del servicio HTTP

Se verifica la respuesta HTTP desde la dirección IP pública de la instancia EC2:

```bash
curl -I http://184.195.65.11
```

Respuesta recibida:

```http
HTTP/1.1 200 OK
Server: nginx/1.28.3 (Ubuntu)
Date: Fri, 11 Dec 2026 12:38:10 GMT
Content-Type: text/html
Content-Length: 3988
Last-Modified: Fri, 11 Dec 2026 12:37:17 GMT
Connection: keep-alive
ETag: "6b1bee7d-f94"
Accept-Ranges: bytes
```

Y accediendo desde un navegador web a `http://184.195.65.11` se carga correctamente la aplicación web estática del juego **2048** (`<title>2048</title>`).

---

## 9. Referencias

- [Docker](https://www.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Dockerfile Reference](https://docs.docker.com/engine/reference/builder/)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Repositorio aplicación 2048](https://github.com/josejuansanchez/2048)
- [Ejemplo GitHub Actions (2048-github-actions)](https://github.com/josejuansanchez/2048-github-actions)
- [Enunciado de la práctica — Implantación de Aplicaciones Web (José Juan Sánchez)](https://josejuansanchez.org/iaw/practica-dockerizar-web/index.html)
