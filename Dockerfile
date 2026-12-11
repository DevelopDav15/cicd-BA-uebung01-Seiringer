# ---------- Stage 1: Build (Maven + JDK) ----------
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src

# Zuerst nur die pom.xml kopieren: Abhaengigkeiten landen in einem eigenen,
# gecachten Layer und werden nur neu geladen, wenn sich die pom.xml aendert.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

# Dann den Quellcode kopieren und bauen (inkl. Unit-Tests)
COPY src ./src
RUN mvn -B package dependency:copy-dependencies -DincludeScope=runtime && ls -la target target/dependency

# ---------- Stage 2: Runtime (nur JRE) ----------
FROM eclipse-temurin:21-jre
WORKDIR /app

# Eigener User statt root
RUN useradd --system --uid 10001 appuser

COPY --from=build /src/target/ci-cd-uebung-1.0.0.jar /app/app.jar
# UE04: Runtime-Abhaengigkeiten (inkl. Log4j 2.14.1) ins Image kopieren
COPY --from=build /src/target/dependency/ /app/lib/

USER appuser
# Kein Main-Class-Eintrag im Manifest, daher Start per Classpath + FQCN
ENTRYPOINT ["java", "-cp", "/app/app.jar:/app/lib/*", "com.example.cicd.App"]
