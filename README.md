# DevOps Health Dashboard — Jenkins CI/CD Project

A trending, interview-ready DevOps project: a Spring Boot **health dashboard** app
deployed end-to-end through a Jenkins CI/CD pipeline.

```text
GitHub → Jenkins → Maven Compile → SonarQube Analysis → Build & Test
       → Docker Build → Push to Docker Hub → Deploy to Kubernetes
```

## Why this project is good for interviews

- **Real app, not just "Hello World"** — dashboard page, `/health`, `/api/info`,
  `/api/pipeline` endpoints, plus Spring Boot Actuator health checks.
- **Tests in the pipeline** — JUnit tests run on every build; results are
  published in Jenkins.
- **Code quality gate** — SonarQube static analysis stage.
- **Versioned Docker images** — every build pushes `:<BUILD_NUMBER>` and
  `:latest`, so rollback = redeploy an older tag.
- **Kubernetes best practices** — namespace, 2 replicas, readiness/liveness
  probes on `/health`, CPU/memory requests and limits, NodePort service.

## Project structure

```text
devops-health-dashboard/
├── Dockerfile
├── Jenkinsfile
├── pom.xml
├── sonar-project.properties
├── .gitignore / .dockerignore
├── README.md
├── docs/
│   └── STEPS.md                  ← full step-by-step setup document
├── k8s/
│   └── deployment.yaml           ← Namespace + Deployment + Service
├── scripts/
│   ├── setup-jenkins-server.sh   ← JDK + Jenkins + Maven + Docker + SonarQube
│   └── install-kubernetes.sh     ← single-node kubeadm cluster
└── src/
    ├── main/java/com/dhanashri/healthdashboard/
    │   ├── DevOpsHealthDashboardApplication.java
    │   └── DashboardController.java
    ├── main/resources/application.properties
    └── test/java/com/dhanashri/healthdashboard/
        └── DashboardControllerTest.java
```

## Run locally

Requirements: Java 17 and Maven.

```bash
mvn clean package
java -jar target/devops-health-dashboard.jar
```

Open http://localhost:8080/ — health check at http://localhost:8080/health

## Run with Docker

```bash
mvn clean package
docker build -t devops-health-dashboard:latest .
docker run -p 8080:8080 devops-health-dashboard:latest
```

## Full CI/CD setup

Follow **[docs/STEPS.md](docs/STEPS.md)** — EC2 setup, Jenkins, Maven,
SonarQube, Docker Hub credentials, Kubernetes, webhook and verification,
step by step with screenshots checklist.

## Before running the pipeline — replace these placeholders

1. `YOUR_DOCKERHUB_USERNAME` in `Jenkinsfile` and `k8s/deployment.yaml`
2. Jenkins tools named exactly `jdk`, `maven3`, `sonar-scanner`
3. SonarQube server named exactly `SonarQube` in Jenkins
4. Jenkins credentials: `dockerhub-credentials` (username/password) and
   `kubeconfig` (secret file)

## Security notes

- Never commit Docker Hub passwords, SonarQube tokens or kubeconfig contents.
- This is a learning/demo setup, not a production-hardened deployment.

## Attractive dashboard (v1.1.0)

The home page (`/`) is now a full visual dashboard: live status KPI cards,
the 7-stage CI/CD pipeline flow, stage-time bar chart, quality donut chart,
live API endpoint table and live system info fetched from `/api/info`
(auto-refresh every 15 seconds). Source: `src/main/resources/static/index.html`.
Open `dashboard-preview.html` in any browser to preview it without running
the app (sample data is shown in preview mode).

## Branding update (v1.2.0)

New teal/emerald + amber colour theme, "DB" logo, Dhanashri name and
Cloud & DevOps Engineer title in the header, and a profile card with skill
badges (AWS, Docker, Kubernetes, Jenkins, Terraform, ECS/ECR, GitHub Actions,
SonarQube) at the bottom of the dashboard.
