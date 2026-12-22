# DevOps Health Dashboard — Complete CI/CD Steps Document

**Project:** Spring Boot DevOps Health Dashboard
**Pipeline:** GitHub → Jenkins → Maven → SonarQube → Docker Hub → Kubernetes
**App port:** 8080 · **Jenkins:** 8080 · **SonarQube:** 9000 · **Kubernetes NodePort:** 30081

> Names must match exactly everywhere: Jenkins tools `jdk`, `maven3`,
> `sonar-scanner`; SonarQube server `SonarQube`; credentials
> `dockerhub-credentials` and `kubeconfig`.

---

## STEP 1: Launch the EC2 instance (AWS)

1. AWS Console → EC2 → Launch instance.
2. Name: `jenkins-cicd-server`
3. AMI: **Ubuntu Server 24.04 LTS**
4. Instance type: **t3.large** recommended (Jenkins + SonarQube + Kubernetes on
   one node needs RAM; t2.micro will struggle). Minimum t3.medium.
5. Key pair: create/select your `.pem` key.
6. Storage: 30 GB gp3.
7. Security group inbound rules:

   | Port | Purpose | Source |
   |---|---|---|
   | 22 | SSH | My IP |
   | 8080 | Jenkins + app | My IP (or 0.0.0.0/0 for demo) |
   | 9000 | SonarQube | My IP |
   | 30081 | Kubernetes NodePort (app) | 0.0.0.0/0 for demo |

8. Launch, copy the **Public IPv4 address**.

Connect:

```bash
chmod 400 your-key.pem
ssh -i your-key.pem ubuntu@<PUBLIC-IP>
```

📸 *Screenshot 1: EC2 instance running + security group rules.*

---

## STEP 2: Push this project to GitHub

On your laptop, inside the unzipped project folder:

```bash
git init
git add .
git commit -m "DevOps Health Dashboard with Jenkins CI/CD pipeline"
git branch -M main
git remote add origin https://github.com/<YOUR-USERNAME>/devops-health-dashboard.git
git push -u origin main
```

First edit `Jenkinsfile` and `k8s/deployment.yaml`: replace
`YOUR_DOCKERHUB_USERNAME` with your real Docker Hub username.

📸 *Screenshot 2: GitHub repo with Jenkinsfile, Dockerfile, pom.xml, k8s folder.*

---

## STEP 3: Install JDK, Jenkins, Maven, Docker, SonarQube

### Option A — one script (recommended)

```bash
git clone https://github.com/<YOUR-USERNAME>/devops-health-dashboard.git
cd devops-health-dashboard
bash scripts/setup-jenkins-server.sh
```

### Option B — manual commands

```bash
# 1. Jenkins repository key
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
  | sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

# 2. JDK 21 + Jenkins
sudo apt update
sudo apt install -y openjdk-21-jre
java -version
sudo apt install -y jenkins
sudo systemctl enable jenkins
sudo systemctl start jenkins

# 3. Maven + Docker
sudo apt install -y maven docker.io
mvn -v
sudo systemctl enable --now docker
sudo usermod -aG docker jenkins
sudo usermod -aG docker ubuntu
sudo systemctl restart jenkins
sudo systemctl restart docker

# 4. SonarQube container
sudo docker run -d --name sonarqube -p 9000:9000 sonarqube:community
sudo docker ps

# 5. Jenkins initial admin password
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

📸 *Screenshot 3: `java -version`, `mvn -v`, `docker ps` showing SonarQube.*

---

## STEP 4: Unlock and set up Jenkins GUI

1. Browser → `http://<PUBLIC-IP>:8080`
2. Paste the initial admin password → Continue.
3. Click **Install Suggested Plugins**, wait for completion.
4. Create admin user (username, strong password, full name, email).
5. Save and Continue → Save and Finish → **Start using Jenkins**.

📸 *Screenshot 4: Jenkins dashboard after login.*

---

## STEP 5: Install Jenkins plugins

Manage Jenkins → Plugins → Available plugins → install:

- **Pipeline Stage View** (nice stage-wise view)
- **Eclipse Temurin Installer** (JDK auto-install)
- **Maven Integration**
- **SonarQube Scanner**
- **Docker Pipeline** (search "Docker", install Docker + Docker Pipeline)

Restart Jenkins when installation completes (tick the restart checkbox).

---

## STEP 6: Configure Jenkins tools

Manage Jenkins → Tools:

1. **JDK installations** → Add JDK → Name: `jdk` → Install automatically →
   Add installer → Install from adoptium.net (JDK 17 or 21).
2. **Maven installations** → Add Maven → Name: `maven3` → Install automatically.
3. **SonarQube Scanner installations** → Add → Name: `sonar-scanner` →
   Install from Maven Central.
4. **Save.**

---

## STEP 7: Configure SonarQube

1. Browser → `http://<PUBLIC-IP>:9000` → login `admin` / `admin` → set a new password.
2. Create local project: Project key `devops-health-dashboard`,
   Display name `devops-health-dashboard`, branch `main`.
3. My Account → Security → Generate token:
   Name `jenkins-token`, Type **Global Analysis Token**, Expires 30 days.
   Copy the token and save it safely.
4. Back in Jenkins: Manage Jenkins → System → SonarQube servers → Add:
   - Name: `SonarQube`
   - Server URL: `http://<PUBLIC-IP>:9000/`
   - Authentication token: Add → Secret text → paste token → Create → select it.
5. **Save.**

📸 *Screenshot 5: SonarQube project created + token generated (hide the token).*

---

## STEP 8: Docker Hub setup + Jenkins credentials

1. dockerhub.com → Create repository: `devops-health-dashboard` (public).
2. Docker Hub → Account Settings → Personal access tokens → Generate token.
3. Jenkins: Manage Jenkins → Credentials → System → Global → Add Credentials:
   - Kind: **Username with password**
   - Username: your Docker Hub username
   - Password: the access token (not your account password)
   - ID: `dockerhub-credentials`
4. Create.

📸 *Screenshot 6: Docker Hub repository page.*

---

## STEP 9: Install Kubernetes (single-node, kubeadm)

On the EC2 terminal:

```bash
cd ~/devops-health-dashboard
sudo bash scripts/install-kubernetes.sh
kubectl get nodes        # wait 1-2 minutes until STATUS = Ready
kubectl get pods -A
```

Then give Jenkins access to the cluster:

```bash
sudo cp /etc/kubernetes/admin.conf ~/kubeconfig-for-jenkins
sudo chown ubuntu:ubuntu ~/kubeconfig-for-jenkins
```

Download that file to your laptop (`scp`), then in Jenkins:
Manage Jenkins → Credentials → Global → Add Credentials:
- Kind: **Secret file**
- File: `kubeconfig-for-jenkins`
- ID: `kubeconfig`

> Demo shortcut: if Jenkins runs on the same EC2, the kubeconfig above works
> as-is. Never commit it to GitHub.

📸 *Screenshot 7: `kubectl get nodes` showing Ready.*

---

## STEP 10: Create the Jenkins pipeline job

1. Dashboard → New Item → Name: `devops-health-dashboard` → **Pipeline** → OK.
2. Pipeline → Definition: **Pipeline script from SCM**.
3. SCM: Git → Repository URL: your GitHub repo URL → Branch: `*/main`.
4. Script Path: `Jenkinsfile`.
5. (Optional) Build Triggers → tick **GitHub hook trigger for GITScm polling**
   if you set up the webhook in Step 12.
6. Save → **Build Now**.

Pipeline stages you will see:

```text
Git Checkout → Code Compile → SonarQube Analysis → Build and Test
→ Docker Build → Push to Docker Hub → Deploy to Kubernetes
```

📸 *Screenshot 8: Pipeline stage view, all stages green.*

---

## STEP 11: Verify everything

```bash
# On EC2
kubectl get pods,svc -n devops-demo
kubectl rollout status deployment/devops-health-dashboard -n devops-demo
```

In the browser:

- App: `http://<PUBLIC-IP>:30081/` → dashboard page, status UP
- Health: `http://<PUBLIC-IP>:30081/health` → `{"status":"UP",...}`
- Pipeline info: `http://<PUBLIC-IP>:30081/api/pipeline`
- SonarQube: `http://<PUBLIC-IP>:9000` → project analysis result
- Docker Hub: image tags `:<build-number>` and `:latest` present

📸 *Screenshot 9: App dashboard in browser + SonarQube result + Docker Hub tags.*

---

## STEP 12: Auto-build on every GitHub push (webhook)

1. GitHub repo → Settings → Webhooks → Add webhook.
2. Payload URL: `http://<PUBLIC-IP>:8080/github-webhook/`
3. Content type: `application/json` → Add webhook.
4. Make a small code change, commit and push — Jenkins should start a build
   automatically within a few seconds.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Jenkins page not opening | Check security group port 8080; `sudo systemctl status jenkins` |
| `docker: permission denied` in pipeline | `sudo usermod -aG docker jenkins` then restart Jenkins + Docker |
| SonarQube stage fails | Check server name is exactly `SonarQube`; token not expired; SonarQube container running (`docker ps`) |
| Maven/JDK tool not found | Tool names must be exactly `jdk` and `maven3` in Manage Jenkins → Tools |
| Docker push denied | Credential ID must be `dockerhub-credentials`; image name must start with your Docker Hub username |
| Pod `ImagePullBackOff` | Image name/tag wrong, or repo is private; check `kubectl describe pod -n devops-demo` |
| Pod CrashLoopBackOff | `kubectl logs -n devops-demo deploy/devops-health-dashboard` |
| NodePort page not opening | Security group port 30081 open; pod Ready; `kubectl get svc -n devops-demo` |
| Kubernetes install fails | Re-run script on a fresh instance; check RAM (use t3.large) |

---

## How to explain this project in an interview (60 seconds)

> "I built a Spring Boot health dashboard and deployed it with a complete
> Jenkins CI/CD pipeline. Code is pushed to GitHub, Jenkins checks it out,
> compiles with Maven, runs SonarQube static analysis, builds and runs JUnit
> tests, creates a Docker image tagged with the build number, pushes it to
> Docker Hub, and deploys to Kubernetes with a rolling update. The
> deployment uses readiness and liveness probes on the `/health` endpoint,
> resource limits, and two replicas. If a build fails at any stage, the
> pipeline stops and the previous version keeps running — and rollback is
> simply redeploying an older image tag."

## Cleanup (avoid AWS billing)

```bash
kubectl delete namespace devops-demo
sudo docker rm -f sonarqube
# Then stop/terminate the EC2 instance from the AWS Console.
```
