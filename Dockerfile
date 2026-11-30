# Capa base de nuestra imagen
FROM nginx:1.31.10

# Capa de instalación de dependencias
RUN apt-get update && apt-get install -y git && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Capa de copia de archivos de la aplicación web
RUN git clone https://github.com/josejuansanchez/2048.git && mv 2048/* /usr/share/nginx/html

CMD ["nginx", "-g", "daemon off;"]
