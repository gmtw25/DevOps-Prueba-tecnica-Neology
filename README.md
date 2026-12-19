# Mejoras DevOps

Este documento resume únicamente los cambios realizados en las imágenes Docker y en el pipeline de integración continua.

## Imágenes Docker

### Backend

El `backend/Dockerfile` ahora incluye:

- Build multi-stage con Maven y una imagen final JRE.
- Ejecución con el usuario no privilegiado `appuser`.
- `ARG JAR_FILE` para hacer configurable el nombre del artefacto generado por Maven.
- Imágenes base fijadas mediante digest para hacer reproducibles los builds.
- `HEALTHCHECK` contra `/actuator/health`.
- Instalación de `curl` para realizar la comprobación de salud.

También se agregó `backend/.dockerignore` para excluir `target/`, archivos de Git, configuraciones de IDE, logs y temporales.

### Frontend

El `frontend/Dockerfile` ahora incluye:

- Build multi-stage con Node.js y Nginx sin privilegios.
- Imágenes base fijadas mediante digest.
- `ARG DIST_DIR` para configurar la carpeta generada por Angular.
- `HEALTHCHECK` para comprobar que Nginx sirva la aplicación en el puerto `8080`.
- Comentarios mínimos en español para documentar las decisiones principales.

También se agregó `frontend/.dockerignore` para excluir `node_modules/`, `dist/`, archivos de Git, configuraciones de IDE, logs y temporales.

## Pipeline CI

El workflow se encuentra en `.github/workflows/ci.yml` y se ejecuta únicamente cuando hay un `push` a la rama `candidate/julio-sosa`.

El pipeline tiene tres jobs:

1. `validate-local`
   - Configura Java 17 y Node.js 20.
   - Reutiliza `scripts/verify.sh`.
   - Ejecuta las pruebas del backend.
   - Instala las dependencias del frontend con `npm ci`.
   - Compila el frontend.
   - Ejecuta `npm audit --audit-level=high`.

2. `backend-image`
   - Construye la imagen Docker del backend.
   - Solo se ejecuta si `validate-local` termina correctamente.

3. `frontend-image`
   - Construye la imagen Docker del frontend.
   - Solo se ejecuta si `validate-local` termina correctamente.

Las imágenes se construyen con Docker Buildx y utilizan cachés independientes para backend y frontend. Actualmente no se publican en un registry porque se usa `push: false`.

### Publicación en ECR

El CI publica las imágenes en `parking-demo/backend` y `parking-demo/frontend`.
Configura en GitHub Actions el secreto `AWS_ROLE_TO_ASSUME` con el ARN del rol IAM autorizado para publicar en ECR.

## Comandos principales

Validar localmente backend y frontend:

```bash
./scripts/verify.sh
```

Construir el backend:

```bash
docker build -t parking-backend:local ./backend
```

Construir el frontend:

```bash
docker build -t parking-frontend:local ./frontend
```

## Arquitectura propuesta para producción

```text
GitHub Actions → ECR → ECS Fargate → RDS PostgreSQL
                         ↑
                 Application Load Balancer
```

- **ECR:** almacena las imágenes Docker.
- **ECS Fargate:** ejecuta frontend y backend sin administrar servidores.
- **Application Load Balancer:** recibe y distribuye el tráfico.
- **RDS PostgreSQL:** proporciona la base de datos administrada.
- **Security Groups:** controlan la comunicación entre servicios.
- **Terraform:** define y administra la infraestructura como código.

Esta arquitectura mantiene los servicios separados, permite health checks y facilita futuros despliegues y escalamiento.
