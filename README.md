# «Dockerizar» una web estática y publicarla en Docker Hub

- **Módulo:** Implantación de Aplicaciones Web (Curso 2026/2027)
- **Imagen en Docker Hub:** https://hub.docker.com/r/aelm819/2048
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
├── images/
│   ├── 01-docker-build.jpg
│   ├── 02-docker-login-push.jpg
│   ├── 03-dockerhub-tags.jpg
│   ├── 04-github-secrets.png
│   ├── 05-github-actions.png
│   └── 06-web-2048.png
├── Dockerfile
├── compose.yaml
└── README.md
```

---

## 3. Creación del archivo `Dockerfile`

En primer lugar se crea el archivo `Dockerfile` en la raíz del repositorio cumpliendo todos los requisitos de la práctica:

1. **Imagen base (`FROM ubuntu:latest`):** se utiliza la última versión de Ubuntu como imagen base.
2. **Instalación de dependencias (`RUN apt-get ...`):** se actualiza el índice de paquetes, se instalan `nginx` (servidor web) y `git` (necesario para clonar el repositorio con la web estática), y se limpia la caché de `apt` para reducir el tamaño de la imagen.
3. **Clonado de la aplicación web estática:** se elimina el contenido por defecto de `/var/www/html` (directorio raíz que utiliza Nginx por defecto en Ubuntu), se clona el repositorio `https://github.com/josejuansanchez/2048.git` en `/var/www/html` y se elimina la carpeta `.git` para no exponer metadatos innecesarios.
4. **Exposición del puerto (`EXPOSE 80`):** indica que el servicio Nginx escuchará en el puerto `80`.
5. **Comando de arranque (`CMD ["nginx", "-g", "daemon off;"]`):** inicia Nginx en primer plano para que el contenedor permanezca en ejecución.

Contenido de `Dockerfile`:

```dockerfile
# Imagen base: última versión de Ubuntu
FROM ubuntu:latest


# Instalación de Nginx y Git
RUN apt-get update && \
    apt-get install -y nginx git && \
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

Desde el directorio del proyecto, se construye la imagen Docker a partir del `Dockerfile` con el nombre `2048`:

```bash
docker build -t 2048 .
```

![Construcción de la imagen con docker build](images/01-docker-build.jpg)

### 4.2. Etiquetado para Docker Hub

Para poder publicar la imagen en Docker Hub bajo el usuario `aelm819`, se le asignan las etiquetas `1.0` y `latest`:

```bash
docker tag 2048 aelm819/2048:1.0
docker tag 2048 aelm819/2048:latest
```

### 4.3. Comprobación de las imágenes generadas

Con `docker images` se verifica que la imagen se ha creado y etiquetado correctamente:

```bash
docker images
```

```text
IMAGE                 ID             DISK USAGE   CONTENT SIZE
2048:latest           f0e4774804c8   312MB        77.7MB
aelm819/2048:1.0      f0e4774804c8   312MB        77.7MB
aelm819/2048:latest   f0e4774804c8   312MB        77.7MB
```

---

## 5. Publicación de la imagen en Docker Hub

En primer lugar se inicia sesión en Docker Hub indicando el usuario (`aelm819`) y utilizando un *Personal Access Token* (PAT) generado desde la sección **Account Settings → Security** de Docker Hub:

```bash
docker login -u aelm819
```

Una vez iniciada la sesión (`Login Succeeded`), se publican ambas etiquetas en Docker Hub mediante `docker push`:

```bash
docker push aelm819/2048:1.0
docker push aelm819/2048:latest
```

![Inicio de sesión y publicación en Docker Hub](images/02-docker-login-push.jpg)

Finalmente, se comprueba en la interfaz web de Docker Hub (https://hub.docker.com/r/aelm819/2048) que el repositorio público contiene las dos etiquetas (`1.0` y `latest`):

![Repositorio y etiquetas en Docker Hub](images/03-dockerhub-tags.jpg)

---

## 6. Publicación automática en Docker Hub con GitHub Actions

Para automatizar la construcción y publicación de la imagen cada vez que se realiza un `push` a la rama `main`, se crea una etiqueta semántica (`v*.*.*`) o se ejecuta manualmente (`workflow_dispatch`), se ha creado el flujo de trabajo `.github/workflows/publish-to-docker-hub.yml`:

```yaml
name: Publish image to Docker Hub

on:
  push:
    branches: [ "main" ]
    tags: [ 'v*.*.*' ]
  workflow_dispatch:

env:
  REGISTRY: docker.io
  IMAGE_NAME: 2048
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

### 6.1. Configuración de *Secrets* en GitHub

Para permitir que GitHub Actions se autentique de forma segura contra Docker Hub sin exponer credenciales en el código, se han añadido dos *Repository secrets* en **Settings → Secrets and variables → Actions**:

| Secret | Descripción |
| :--- | :--- |
| `DOCKERHUB_USERNAME` | Nombre de usuario en Docker Hub (`aelm819`). |
| `DOCKERHUB_TOKEN` | Token de acceso generado en la sección **Security** de Docker Hub con permisos de lectura y escritura. |

![Configuración de secrets en GitHub Actions](images/04-github-secrets.png)

### 6.2. Verificación del workflow

Al realizar un `push` sobre la rama `main`, GitHub Actions ejecuta automáticamente el job `build`, construye la imagen con Buildx y la publica en `docker.io/aelm819/2048:latest` completándose correctamente:

![Ejecución exitosa del workflow en GitHub Actions](images/05-github-actions.png)

---

## 7. Despliegue de la aplicación web en AWS EC2 con Docker Compose

### 7.1. Preparación de la instancia Amazon EC2

El despliegue se realiza sobre una máquina virtual **Amazon EC2** con Ubuntu, con el puerto `80` (HTTP) abierto en las reglas de entrada del grupo de seguridad y con Docker y Docker Compose instalados:

- **Docker:** `29.9.3`
- **Docker Compose:** `v5.7.1`
- **Dirección IP pública:** `184.195.65.11`

### 7.2. Archivo `compose.yaml`

Se crea el archivo `compose.yaml` cumpliendo los requisitos del enunciado:

- Utiliza directamente la imagen publicada en Docker Hub con etiqueta explícita (`aelm819/2048:1.0`), sin emplear la directiva `build`.
- Mapea el puerto `80` del contenedor con el puerto `80` de la máquina virtual (`80:80`).
- Configura la política de reinicio `restart: always` para que el contenedor se reinicie automáticamente ante cualquier detención inesperada.

```yaml
services:
  web:
    image: aelm819/2048:1.0
    ports:
      - 80:80
    restart: always
```

### 7.3. Puesta en marcha

En el directorio donde se encuentra `compose.yaml`, se descarga la imagen desde Docker Hub y se levanta el contenedor en segundo plano:

```bash
docker compose pull
docker compose up -d
```

---

## 8. Verificación del despliegue

### 8.1. Estado del contenedor

Se comprueba que el contenedor está en ejecución y escuchando en el puerto `80`:

```bash
docker compose ps
```

```text
NAME                          IMAGE              COMMAND                  SERVICE   CREATED         STATUS         PORTS
practica-34-daw-26-27-web-1   aelm819/2048:1.0   "nginx -g 'daemon of…"   web       3 seconds ago   Up 2 seconds   0.0.0.0:80->80/tcp, [::]:80->80/tcp
```

### 8.2. Comprobación del servicio HTTP y acceso desde navegador

Se verifica la respuesta HTTP desde la dirección IP pública de la instancia EC2:

```bash
curl -I http://184.195.65.11
```

```http
HTTP/1.1 200 OK
Server: nginx/1.28.3 (Ubuntu)
Date: Fri, 11 Dec 2026 12:47:01 GMT
Content-Type: text/html
Content-Length: 3988
Last-Modified: Fri, 11 Dec 2026 12:46:23 GMT
Connection: keep-alive
ETag: "6b1bf09f-f94"
Accept-Ranges: bytes
```

Por último, al acceder desde un navegador web a `http://184.195.65.11`, se comprueba que la aplicación web estática **2048** carga y funciona correctamente:

![Aplicación web 2048 desplegada en AWS EC2](images/06-web-2048.png)

---

## 9. Referencias

- [Docker](https://www.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Dockerfile Reference](https://docs.docker.com/engine/reference/builder/)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Repositorio aplicación 2048](https://github.com/josejuansanchez/2048)
- [Ejemplo GitHub Actions (2048-github-actions)](https://github.com/josejuansanchez/2048-github-actions)
- [Enunciado de la práctica — Implantación de Aplicaciones Web (José Juan Sánchez)](https://josejuansanchez.org/iaw/practica-dockerizar-web/index.html)
