# ---------- Fase 1: fabricar el QR (esta fase NO llega a la imagen final) ----------
FROM alpine:3 AS qr
ARG GITHUB_URL=https://github.com/lkyjovska/lenka-web-segura
RUN apk add --no-cache libqrencode-tools \
 && qrencode -s 8 -m 2 -o /qr.png "${GITHUB_URL}"

# ---------- Fase 2: imagen final, nginx sin privilegios ----------
FROM nginxinc/nginx-unprivileged:alpine
LABEL maintainer="Lenka Kyjovska" description="Web blindada de la practica 12"

# Parches de seguridad del sistema base (hace falta root solo para esto)
USER root
RUN apk upgrade --no-cache
USER 101

# Contenido: propiedad de root, nginx solo puede leerlo
COPY index.html /usr/share/nginx/html/index.html
COPY --from=qr /qr.png /usr/share/nginx/html/qr.png

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s CMD wget -q -O /dev/null http://127.0.0.1:8080/ || exit 1
