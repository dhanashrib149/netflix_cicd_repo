@echo off
echo Building DevOps Health Dashboard...
call mvn clean package
if errorlevel 1 (
  echo Build failed. Check Java 17+ and Maven are installed: java -version, mvn -v
  pause
  exit /b 1
)
echo Starting app... Open http://localhost:8080/
java -jar target\devops-health-dashboard.jar
pause
