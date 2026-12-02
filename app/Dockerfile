# Giai doan 1: Build JAR bang JDK 17 + Gradle Wrapper
FROM eclipse-temurin:17-jdk-alpine AS build
WORKDIR /src

COPY gradlew settings.gradle build.gradle ./
COPY gradle ./gradle
RUN sed -i 's/\r$//' gradlew && chmod +x gradlew \
    && ./gradlew dependencies --no-daemon || true

COPY src ./src
RUN ./gradlew bootJar -x test --no-daemon

# Giai doan 2: Runtime gon nhe chi co JRE 17
FROM eclipse-temurin:17-jre-alpine

RUN apk add --no-cache curl \
    && addgroup -g 1001 -S appgroup \
    && adduser -u 1001 -S -G appgroup appuser

WORKDIR /app
COPY --from=build --chown=1001:1001 /src/build/libs/shoplite.jar /app/shoplite.jar

ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

USER 1001
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]