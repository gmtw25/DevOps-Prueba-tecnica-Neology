# Mejoras DevOps

La aplicación usa Angular, Spring Boot y PostgreSQL. Docker Compose permite ejecutarla localmente y Terraform propone su despliegue en AWS.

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

El workflow se encuentra en `.github/workflows/ci.yml` y se ejecuta cuando hay un `push` a la rama `candidato/julio-sosa`.

El pipeline tiene las siguientes etapas:

1. `validate-local`
   - Configura Java 17 y Node.js 20.
   - Reutiliza `scripts/verify.sh`.
   - Ejecuta las pruebas del backend.
   - Instala las dependencias del frontend con `npm ci`.
   - Compila el frontend.
   - Ejecuta `npm audit --audit-level=high` y analiza Terraform con Trivy.

2. `scan-images`
   - Construye y analiza ambas imágenes con Trivy.
   - Guarda las imágenes aprobadas como artefactos temporales.

3. `backend-image` y `frontend-image`
   - Publican las imágenes analizadas en ECR con el SHA del commit.
   - Se ejecutan cuando ambas imágenes y todas las validaciones anteriores pasan.

Las imágenes se construyen con Docker Buildx y utilizan cachés independientes para backend y frontend. Los hallazgos HIGH y CRITICAL de Trivy y los hallazgos de npm audit de nivel high o superior bloquean la publicación. La infraestructura de demostración puede producir hallazgos que habrá que corregir o aceptar explícitamente antes de publicar.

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

## Secretos y ambientes

RDS genera y administra la contraseña maestra en Secrets Manager. ECS obtiene el campo `password` al iniciar el backend mediante su rol de ejecución, que tiene permiso de lectura limitado al secreto de esa instancia. No hace falta proporcionar una contraseña en las variables de Terraform. El contenedor recibe `DB_PASSWORD` como variable de entorno.

Para cada ambiente, usa una configuración y un estado de Terraform independientes. Copia `terraform/terraform.tfvars.example` a un archivo local de variables y ajusta la región, el prefijo del proyecto y las imágenes de ese ambiente. El ejemplo no contiene credenciales. Protege el estado y sus respaldos, ya que pueden contener valores sensibles de despliegues anteriores, incluso si se marcaron como sensibles. Antes de migrar una instancia existente, revisa el plan y el impacto de cambiar a una contraseña administrada por RDS.

RDS administra la rotación del secreto. Tras una rotación, fuerza un nuevo despliegue del servicio backend para que las tareas reciban la versión actual y comprueba que se conectan a PostgreSQL. Coordina la rotación y el reinicio para reducir interrupciones. Una suscripción a una clave KMS administrada por el cliente requeriría también permiso `kms:Decrypt` limitado a esa clave.

## Análisis locales

Con Trivy instalado, ejecuta `trivy config --severity HIGH,CRITICAL --exit-code 1 terraform` y, para cada imagen construida localmente, `trivy image --severity HIGH,CRITICAL --exit-code 1 parking-backend:local` o `trivy image --severity HIGH,CRITICAL --exit-code 1 parking-frontend:local`. Ejecuta `npm audit --audit-level=high` desde `frontend/`. Los resultados dependen de las bases de datos de vulnerabilidades disponibles en el momento del análisis.
