# check=skip=FromPlatformFlagConstDisallowed,InvalidDefaultArgInFrom
# Versiones ARM de las imágenes que OpenCDMP
# Lo usamos en docker-compose.arm.yml

ARG IMAGEN
ARG PROXY_TAG

FROM --platform=linux/amd64 ${IMAGEN} AS oficial

# API, notificaciones, anotaciones, exportadores, evaluador y conectores de depósito.
FROM eclipse-temurin:21-jre-noble AS java
COPY --from=oficial /app /app
ENV SERVER_PORT=8080
EXPOSE 8080
# Cada imagen trae un solo .jar en /app, con distinto nombre.
ENTRYPOINT ["sh", "-c", "exec java -Dspring.config.additional-location=file:/config/ -Dspring.profiles.active=\"$PROFILE\" -Djava.security.egd=file:/dev/./urandom -jar /app/*.jar"]

# Interfaz web.
FROM nginx:${PROXY_TAG} AS web
COPY --from=oficial /start_nginx.sh /start_nginx.sh
COPY --from=oficial /usr/share/nginx/html /usr/share/nginx/html
COPY --from=oficial /tmp/log /tmp/log
EXPOSE 8080
ENTRYPOINT ["sh", "/start_nginx.sh"]
