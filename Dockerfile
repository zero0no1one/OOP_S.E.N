FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build
COPY backend/pom.xml ./pom.xml
COPY backend/src ./src
RUN mvn -B package -DskipTests
FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /build/target/studyspot-api-1.0.0.jar ./app.jar
COPY backend/supabase-ca.crt ./supabase-ca.crt
ENV SERVER_ADDRESS=0.0.0.0
ENV SERVER_PORT=10000
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=65"
EXPOSE 10000
ENTRYPOINT ["java", "-jar", "app.jar"]
