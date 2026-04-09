FROM maven:3.9.3-eclipse-temurin-20-alpine AS builder
#Create build directory
ARG VERSION
WORKDIR /usr/src/app
COPY . .
RUN  wget -O YandexInternalRootCA.crt https://storage.yandexcloud.net/cloud-certs/CA.pem \
     && mvn package

FROM bellsoft/liberica-runtime-container:jre-17-slim-musl

#Create app directory
WORKDIR /usr/src/app

COPY --from=builder /usr/src/app/YandexInternalRootCA.crt .
RUN keytool -importcert -file YandexInternalRootCA.crt \
    -alias yandex -cacerts -storepass changeit -noprompt \
    && rm -f YandexInternalRootCA.crt

COPY --from=builder /usr/src/app/target/sausage-store-report-1.0.0.jar sausage-store-report.jar

ENTRYPOINT ["java", "-jar", "./sausage-store-report.jar"]
EXPOSE 8080
