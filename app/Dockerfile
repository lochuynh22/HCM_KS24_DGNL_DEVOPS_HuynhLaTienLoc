FROM gradle:8.10.2-jdk17 AS build
WORKDIR /workspace
COPY build.gradle settings.gradle ./
COPY src/main ./src/main
RUN gradle --no-daemon bootJar

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}
COPY --from=build /workspace/build/libs/shoplite.jar ./shoplite.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "shoplite.jar"]
