FROM maven:3.9.3-eclipse-temurin-20-alpine as builder
ARG VERSION
WORKDIR /usr/src/app

COPY ./src ./src
COPY *.xml ./

RUN wget -O  YandexInternalRootCA.crt https://storage.yandexcloud.net/cloud-certs/CA.pem \
    && mvn -B package -Drevision=${VERSION} -Dmaven.test.skip=true \
    && ls -lah target \
    && JAR_FILE=$(find target -maxdepth 1 -type f -name "*.jar" ! -name "original-*.jar" | head -n 1) \
    && test -n "$JAR_FILE" \
    && cp "$JAR_FILE" target/sausage-store.jar

# шаг релиза
FROM bellsoft/liberica-runtime-container:jre-17-slim-musl
ARG VERSION
WORKDIR /app

RUN apk add --no-cache curl

COPY --from=builder /usr/src/app/YandexInternalRootCA.crt .
RUN keytool -importcert -file YandexInternalRootCA.crt \
    -alias yandex -cacerts -storepass changeit -noprompt \
    && rm -rf YandexInternalRootCA.crt \
    && addgroup --system jaruser \
    && adduser -S -s /bin/false -G jaruser jaruser -D -H

COPY --chown=jaruser:jaruser \
     --from=builder /usr/src/app/target/sausage-store.jar ./sausage-store.jar

EXPOSE 8080
USER jaruser
ENTRYPOINT ["java", "-jar", "-Dmyserver.bindPort=8080", "/app/sausage-store.jar"]
