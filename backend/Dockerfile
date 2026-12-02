# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : backend/Dockerfile
# Autor        : Jesus Duarte
# Descripcion  : Imagen de la API en dos etapas (multi-stage):
#   Etapa 1 (build)  : usa el SDK de .NET (pesado) para compilar.
#   Etapa 2 (final)  : usa solo el runtime ASP.NET (liviano) para ejecutar.
# Asi la imagen final es pequena y no lleva el compilador.
# =============================================================================

# ---------- Etapa 1: compilar ----------
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# Primero copiamos solo el .csproj y restauramos paquetes NuGet.
# Docker guarda esta capa en cache: si no cambian los paquetes, no se repite.
COPY InventarioPro.Api.csproj .
RUN dotnet restore

# Ahora copiamos el resto del codigo y publicamos en modo Release.
COPY . .
RUN dotnet publish -c Release -o /app --no-restore

# ---------- Etapa 2: ejecutar ----------
FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .

# .NET 10 escucha en el puerto 8080 dentro del contenedor.
EXPOSE 8080
ENTRYPOINT ["dotnet", "InventarioPro.Api.dll"]
