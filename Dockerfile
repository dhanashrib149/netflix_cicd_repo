FROM eclipse-temurin:17-jre

WORKDIR /app

# Jenkins/Maven builds the JAR first (mvn clean package), then Docker packages it.
COPY target/devops-health-dashboard.jar app.jar

# Run as a non-root user (security best practice).
RUN useradd --system --uid 10001 appuser && chown -R appuser:appuser /app
USER appuser

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
