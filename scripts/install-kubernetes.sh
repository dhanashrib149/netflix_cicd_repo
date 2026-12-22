#!/bin/bash
# Single-node Kubernetes (kubeadm) installer for Ubuntu 22.04/24.04 on EC2.
# Run as root:  sudo bash scripts/install-kubernetes.sh
set -e

echo "......... INSTALLING KUBERNETES ........."

apt-get update
apt-get install -y curl apt-transport-https ca-certificates gnupg lsb-release containerd

swapoff -a
sed -i '/ swap / s/^/#/' /etc/fstab || true

modprobe overlay
modprobe br_netfilter

cat > /etc/sysctl.d/k8s.conf <<'EOT'
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOT
sysctl --system

KUBE_LATEST=$(curl -L -s https://dl.k8s.io/release/stable.txt | awk 'BEGIN { FS="." } { printf "%s.%s", $1, $2 }')
mkdir -p /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/${KUBE_LATEST}/deb/Release.key" \
  | gpg --dearmor --batch --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${KUBE_LATEST}/deb/ /" \
  | tee /etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

mkdir -p /etc/containerd
containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/' > /etc/containerd/config.toml
systemctl restart containerd
systemctl enable kubelet

kubeadm reset -f || true
kubeadm init --pod-network-cidr=10.244.0.0/16 --service-cidr=10.96.0.0/16 --skip-token-print

mkdir -p "$HOME/.kube"
cp -f /etc/kubernetes/admin.conf "$HOME/.kube/config"
chown "$(id -u):$(id -g)" "$HOME/.kube/config"

kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

# Allow pods to run on the single control-plane node (demo cluster only).
kubectl taint nodes --all node-role.kubernetes.io/control-plane- || true

kubectl get nodes -o wide
echo "......... KUBERNETES INSTALLATION COMPLETED ........."
echo "Wait 1-2 minutes, then run: kubectl get nodes"
