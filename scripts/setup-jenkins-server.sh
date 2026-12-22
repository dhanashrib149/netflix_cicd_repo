#!/bin/bash
# Installs JDK 21, Jenkins, Maven and Docker on Ubuntu 22.04/24.04 (EC2).
# Run:  bash scripts/setup-jenkins-server.sh
set -e

echo "=== 1. Jenkins repository + JDK 21 ==="
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
  | sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

sudo apt update
sudo apt install -y openjdk-21-jre
java -version

echo "=== 2. Jenkins ==="
sudo apt install -y jenkins
sudo systemctl enable jenkins
sudo systemctl start jenkins

echo "=== 3. Maven + Docker ==="
sudo apt install -y maven docker.io
mvn -v
sudo systemctl enable --now docker
sudo usermod -aG docker jenkins
sudo usermod -aG docker "$USER"
sudo systemctl restart jenkins
sudo systemctl restart docker

echo "=== 4. SonarQube (Docker container, port 9000) ==="
sudo docker rm -f sonarqube 2>/dev/null || true
sudo docker run -d --name sonarqube -p 9000:9000 sonarqube:community
sudo docker ps

echo ""
echo "Jenkins initial admin password:"
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
echo ""
echo "Open Jenkins:   http://<EC2-PUBLIC-IP>:8080"
echo "Open SonarQube: http://<EC2-PUBLIC-IP>:9000  (admin / admin, then change password)"
echo "Log out and back in so Docker group permission applies to your user."
