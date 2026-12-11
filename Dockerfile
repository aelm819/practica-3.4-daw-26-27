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
