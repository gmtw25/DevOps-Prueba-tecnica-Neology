# Digest fijado para que el contenido de la imagen sea reproducible.
FROM maven:3.9.9-eclipse-temurin-17@sha256:f58d59b6273e785ac0a4477f6e9b5ba1d7731c75b906c0f7b34076f1851318cc AS build

WORKDIR /workspace
COPY pom.xml ./
RUN mvn --batch-mode dependency:go-offline
COPY src ./src
RUN mvn --batch-mode clean package -DskipTests

# Digest fijado para evitar cambios inesperados en la imagen de runtime.
FROM eclipse-temurin:17-jre-jammy@sha256:5a08413e590b6e5a47435cd77447bd965c76317a627dcc9b8239a43db5bde096

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system appgroup \
    && useradd --system --gid appgroup --home-dir /app appuser

WORKDIR /app

# Nombre del JAR generado por Maven
ARG JAR_FILE=parking-api-1.0.0.jar

COPY --from=build --chown=appuser:appgroup /workspace/target/${JAR_FILE} /app/app.jar

USER appuser
EXPOSE 8080

# Verifica que Spring Boot responda correctamente.
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD curl --fail --silent http://localhost:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-jar", "/app/app.jar"]

