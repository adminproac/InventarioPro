# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : frontend/Dockerfile
# Autor        : Jesus Duarte
# Descripcion  : Imagen del frontend en dos etapas (multi-stage):
#   Etapa 1 (build) : Node.js compila Angular -> archivos estaticos en dist/.
#   Etapa 2 (final) : nginx (muy liviano) sirve esos archivos y hace de proxy
#                     hacia la API (ver nginx.conf).
# =============================================================================

# ---------- Etapa 1: compilar Angular ----------
FROM node:24-alpine AS build
WORKDIR /app

# Instalamos dependencias primero (capa en cache si package.json no cambia).
COPY package*.json ./
RUN npm ci

# Copiamos el codigo y compilamos en modo produccion.
COPY . .
RUN npm run build

# ---------- Etapa 2: servir con nginx ----------
FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/frontend/browser /usr/share/nginx/html
EXPOSE 80
