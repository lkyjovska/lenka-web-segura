<div align="center">

# 🛡️ Lenka Web Segura

**Imagen Docker blindada: sin root, de solo lectura, con los parches al día y revisada con Trivy**

[![Trivy](https://github.com/lkyjovska/lenka-web-segura/actions/workflows/trivy.yml/badge.svg)](https://github.com/lkyjovska/lenka-web-segura/actions/workflows/trivy.yml)
[![Docker Hub](https://img.shields.io/badge/Docker%20Hub-lkyj004%2Flenka--web--segura-1d6fc4?logo=docker&logoColor=white)](https://hub.docker.com/r/lkyj004/lenka-web-segura)
![Vulnerabilidades](https://img.shields.io/badge/HIGH%20%2F%20CRITICAL-0-059669)
![Usuario](https://img.shields.io/badge/usuario-sin%20root-059669)

🌐 **En vivo:** [blindada.conocimiento-lab.es](https://blindada.conocimiento-lab.es)

</div>

---

## 📌 Qué es

Mi primera imagen, [`lkyj004/lenka-web`](https://github.com/lkyjovska/web-lenka), funcionaba bien… pero al revisarla con **Trivy** aparecieron **6 vulnerabilidades graves**. Este repositorio es la misma idea de web, construida de otra manera para que sea segura desde el principio.

> **La analogía:** un piso con portero. El portero (nginx) no tiene llave maestra, las paredes son de cristal blindado (no se pueden modificar) y la cerradura se cambió por una sin fallos conocidos.

<div align="center">
<img src="docs/img/portada.png" alt="Portada de la web blindada" width="340">
<br><sub>La portada, servida por la imagen. El QR del final apunta a este repositorio.</sub>
</div>

---

## 📊 Antes y después

| | Imagen original | Imagen blindada |
|---|:---:|:---:|
| **Imagen** | `lkyj004/lenka-web:1.2` | `lkyj004/lenka-web-segura:1.0` |
| **Vulnerabilidades HIGH / CRITICAL** | 🟠 **6** (todas en `libxml2`) | 🟢 **0** |
| **Usuario dentro del contenedor** | root | `nginx` (101) |
| **Sistema de archivos** | Escribible | Solo lectura |
| **Herramientas sobrantes** | — | Ninguna (construcción en dos fases) |

<table>
<tr>
<td width="50%"><img src="docs/img/trivy_antes.png" alt="Informe de Trivy antes"><br><sub><b>Antes:</b> 6 fallos HIGH en <code>libxml2</code>, todos con versión arreglada.</sub></td>
<td width="50%"><img src="docs/img/trivy_despues.png" alt="Informe de Trivy después"><br><sub><b>Después:</b> «No Vulnerabilities found».</sub></td>
</tr>
</table>

Los informes completos están en [`docs/informes/`](docs/informes/) (se abren en el navegador).

---

## 🏗️ Cómo se construye y se publica

```mermaid
flowchart LR
  subgraph B["1 · Construir"]
    D["Dockerfile<br>2 fases"] --> Q["Fase 1<br>fabrica el QR"]
    Q -->|"solo qr.png"| F["Fase 2<br>nginx sin root<br>+ parches"]
  end
  F --> T{"Trivy<br>¿fallos?"}
  T -->|"0 HIGH / CRITICAL"| H["Docker Hub<br>lkyj004"]
  subgraph P["2 · Publicar"]
    H --> C["Contenedor<br>solo lectura"] --> N["Nginx Proxy Manager<br>HTTPS"] --> U(["Navegador"])
  end
```

---

## 🔐 Las capas de protección

| Capa | Dónde | Qué hace |
|---|---|---|
| 👤 **Sin root** | `FROM nginxinc/nginx-unprivileged` + `USER 101` | nginx funciona con un usuario sin privilegios y escucha en el **8080** (sin root no se pueden usar puertos por debajo de 1024) |
| 🩹 **Parches al día** | `RUN apk upgrade --no-cache` | Instala las versiones arregladas: así desaparecieron los 6 fallos de `libxml2` |
| 🏭 **Dos fases** | `FROM alpine AS qr` … `COPY --from=qr` | `qrencode` se usa en un «taller» aparte; a la imagen final solo llega `qr.png` |
| 📄 **Contenido intocable** | `COPY` sin cambiar el dueño | Los archivos son de root y nginx solo puede leerlos |
| 🔒 **Solo lectura** | `read_only: true` + `tmpfs: /tmp` | El contenedor no puede modificar nada; solo `/tmp`, en memoria |
| ✂️ **Sin permisos especiales** | `cap_drop: [ALL]` | Se le quitan todas las *capabilities* del kernel |
| 🚫 **Sin escalada** | `no-new-privileges:true` | No puede ganar privilegios aunque encuentre la forma |
| ❤️ **Chequeo de salud** | `HEALTHCHECK` | Docker comprueba cada 30 s que la web responde |
| 🌐 **Sin puertos publicados** | Red `proxy` | Solo Nginx Proxy Manager llega a ella, por su nombre |
| 🤖 **Vigilancia continua** | GitHub Actions | Trivy se pasa en cada cambio y cada lunes |

### Comprobado en el servidor

<img src="docs/img/pruebas_seguridad.png" alt="Pruebas de seguridad">

`whoami` devuelve `nginx`, intentar escribir da `Read-only file system` y Nginx Proxy Manager la alcanza por su nombre (`200`).

---

## 🧯 Un problema curioso (y su arreglo)

Al principio el contenedor salía **`unhealthy`** aunque la web funcionaba. El chequeo llamaba a `localhost`, que en Alpine se resuelve primero como IPv6 (`::1`), y nginx solo escuchaba en IPv4: el script que activa IPv6 al arrancar **no puede escribir** porque el contenedor es de solo lectura.

La seguridad funcionaba tan bien que bloqueaba hasta un cambio automático. Se arregló apuntando el chequeo a `127.0.0.1`.

<img src="docs/img/healthy.png" alt="Contenedor healthy">

---

## 🚀 Cómo usarla

**Probarla rápido:**

```bash
docker run -d --name lenka-web-segura --read-only --tmpfs /tmp \
  --cap-drop ALL --security-opt no-new-privileges:true \
  -p 8080:8080 lkyj004/lenka-web-segura:1.0
```

Y abrir `http://localhost:8080`.

**Construirla desde este repositorio:**

```bash
git clone https://github.com/lkyjovska/lenka-web-segura.git
cd lenka-web-segura
docker build -t lkyj004/lenka-web-segura:1.0 .
docker compose up -d
```

> El `docker-compose.yml` usa la red externa `proxy` de Nginx Proxy Manager. Para probarla sin proxy, usa el `docker run` de arriba.

**Escanearla con Trivy:**

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
  aquasec/trivy:latest image --severity HIGH,CRITICAL lkyj004/lenka-web-segura:1.0
```

---

## 🔍 ¿Qué es Trivy?

[Trivy](https://github.com/aquasecurity/trivy) es un escáner de vulnerabilidades gratuito de Aqua Security. Funciona como la **ITV** de una imagen: hace inventario de todo lo que lleva dentro, lo compara con una base de datos pública de fallos conocidos (los **CVE**) y dice qué está mal, lo grave que es y a qué versión hay que actualizar.

No forma parte de la imagen: se ejecuta aparte, revisa y se va.

---

## 📁 Estructura

```
lenka-web-segura/
├── Dockerfile              # Dos fases: QR + nginx sin root con parches
├── docker-compose.yml      # Solo lectura, sin capabilities, red proxy
├── index.html              # La portada (sin scripts externos)
├── .dockerignore
├── .github/workflows/
│   └── trivy.yml           # Escaneo automático con Trivy
└── docs/
    ├── img/                # Capturas
    └── informes/           # Informes HTML de Trivy (antes y después)
```

---

<div align="center">

**Lenka Kyjovska** · 2º Redes (ASIR) · IES Politécnico Jesús Marín

Práctica 12 · Servicios de Red e Internet y Seguridad y Alta Disponibilidad

Otros proyectos: [web-lenka](https://github.com/lkyjovska/web-lenka) · [practica12-lamp-docker](https://github.com/lkyjovska/practica12-lamp-docker) · [practica12-manuales](https://lkyjovska.github.io/practica12-manuales/)

</div>
