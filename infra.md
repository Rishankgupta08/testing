# Kubernetes Cluster Setup on Google Cloud Platform (GCP)

## Overview

This document outlines the steps to provision, configure, and manage a production‑grade Kubernetes cluster on Google Cloud Platform using Google Kubernetes Engine (GKE). It covers:

- Project and billing setup
- IAM roles and permissions
- Networking (VPC, subnets, firewall)
- Cluster creation with node pools
- Autoscaling and node management
- Cluster security (RBAC, network policies, secrets)
- Monitoring, logging, and alerting
- Backup and disaster recovery
- Cost optimization

The instructions assume you have the Google Cloud SDK (`gcloud`) installed and authenticated with a user that has the necessary permissions.

---

## 1. Prerequisites

| Requirement | Command / Action |
|-------------|------------------|
| Google Cloud SDK | `curl https://sdk.cloud.google.com | bash` |
| `kubectl` | `gcloud components install kubectl` |
| `helm` (optional, for package management) | `curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash` |
| `jq` (JSON processor) | `sudo apt-get install jq` (or equivalent) |

---

## 2. Project Setup

1. **Create a new GCP project** (or use an existing one).  
   ```bash
   gcloud projects create my-gke-project \
     --name="My GKE Project" \
     --set-as-default
   ```

2. **Enable required APIs**.  
   ```bash
   gcloud services enable \
     container.googleapis.com \
     compute.googleapis.com \
     iam.googleapis.com \
     logging.googleapis.com \
     monitoring.googleapis.com
   ```

3. **Set default region and zone**.  
   ```bash
   gcloud config set compute/region us-central1
   gcloud config set compute/zone us-central1-c
   ```

---

## 3. IAM & Permissions

| Role | Purpose | Command |
|------|---------|---------|
| `roles/container.admin` | Full control over GKE resources | `gcloud projects add-iam-policy-binding my-gke-project --member=user:alice@example.com --role=roles/container.admin` |
| `roles/compute.networkAdmin` | Manage VPC, subnets, firewall | `gcloud projects add-iam-policy-binding my-gke-project --member=user:alice@example.com --role=roles/compute.networkAdmin` |
| `roles/iam.serviceAccountUser` | Use service accounts for nodes | `gcloud projects add-iam-policy-binding my-gke-project --member=user:alice@example.com --role=roles/iam.serviceAccountUser` |
| `roles/monitoring.viewer` | View monitoring data | `gcloud projects add-iam-policy-binding my-gke-project --member=user:alice@example.com --role=roles/monitoring.viewer` |

> **Tip**: Use a dedicated service account for GKE node pools and grant it the `roles/container.nodeServiceAccount` role.

---

## 4. Networking

### 4.1 VPC and Subnet

Create a custom VPC with a subnet that will host the cluster.

```bash
gcloud compute networks create gke-vpc \
  --subnet-mode=custom

gcloud compute networks subnets create gke-subnet \
  --network=gke-vpc \
  --range=10.0.0.0/20 \
  --region=us-central1
```

### 4.2 Firewall Rules

Allow internal traffic and SSH for debugging.

```bash
gcloud compute firewall-rules create gke-internal \
  --network=gke-vpc \
  --allow=all \
  --source-ranges=10.0.0.0/20

gcloud compute firewall-rules create gke-ssh \
  --network=gke-vpc \
  --allow=tcp:22 \
  --source-ranges=0.0.0.0/0
```

---

## 5. Cluster Creation

### 5.1 Basic Cluster

```bash
gcloud container clusters create my-gke-cluster \
  --num-nodes=3 \
  --machine-type=e2-standard-4 \
  --network=gke-vpc \
  --subnetwork=gke-subnet \
  --enable-ip-alias \
  --enable-autoscaling \
  --min-nodes=1 \
  --max-nodes=5 \
  --enable-autorepair \
  --enable-autoupgrade \
  --enable-logging=SYSTEM,WORKLOAD \
  --enable-monitoring=SYSTEM,WORKLOAD \
  --enable-network-policy \
  --enable-shielded-nodes
```

### 5.2 Node Pool with Spot Instances

```bash
gcloud container node-pools create spot-pool \
  --cluster=my-gke-cluster \
  --machine-type=e2-standard-4 \
  --num-nodes=0 \
  --max-nodes=10 \
  --preemptible \
  --enable-autoscaling \
  --min-nodes=0 \
  --max-nodes=10
```

### 5.3 Service Account for Nodes

Create a service account and grant it the necessary roles.

```bash
gcloud iam service-accounts create gke-node-sa \
  --display-name="GKE Node Service Account"

gcloud projects add-iam-policy-binding my-gke-project \
  --member=serviceAccount:gke-node-sa@my-gke-project.iam.gserviceaccount.com \
  --role=roles/container.nodeServiceAccount
```

Attach the service account to the node pool.

```bash
gcloud container node-pools update default-pool \
  --cluster=my-gke-cluster \
  --service-account=gke-node-sa@my-gke-project.iam.gserviceaccount.com
```

---

## 6. Cluster Security

### 6.1 RBAC

Enable RBAC (default). Create a cluster role binding for a developer.

```bash
kubectl create clusterrolebinding dev-admin \
  --clusterrole=cluster-admin \
  --user=dev@example.com
```

### 6.2 Network Policies

Deploy Calico for network policies.

```bash
kubectl apply -f https://docs.projectcalico.org/manifests/calico.yaml
```

Create a default deny policy.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny
  namespace: default
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
```

### 6.3 Secrets Management

Use GCP Secret Manager to store sensitive data.

```bash
gcloud secrets create db-password \
  --replication-policy="automatic"

echo -n "supersecret" | gcloud secrets versions add db-password --data-file=-
```

Mount the secret into a pod.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-demo
spec:
  containers:
  - name: app
    image: gcr.io/google-samples/hello-app:1.0
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: db-password
          key: latest
```

---

## 7. Monitoring & Logging

GKE automatically streams logs to Cloud Logging and metrics to Cloud Monitoring. Verify:

```bash
gcloud logging read "resource.type=k8s_cluster AND resource.labels.cluster_name=my-gke-cluster" \
  --limit=10 --format=json
```

Set up alerting:

```bash
gcloud monitoring alert-policies create \
  --display-name="High CPU Usage" \
  --combiner=OR \
  --conditions='{
    "displayName":"CPU > 80%",
    "conditionThreshold":{
      "filter":"metric.type=\"kubernetes.io/container/cpu/usage_time\" AND resource.type=\"k8s_container\"",
      "aggregations":[{"alignmentPeriod":"60s","perSeriesAligner":"ALIGN_RATE"}],
      "thresholdValue":0.8,
      "comparison":"COMPARISON_GT"
    }
  }'
```

---

## 8. Backup & Disaster Recovery

### 8.1 Velero for Cluster Backup

```bash
kubectl create namespace velero
helm repo add vmware-tanzu https://vmware-tanzu.github.io/helm-charts
helm repo update
helm install velero vmware-tanzu/velero \
  --namespace velero \
  --set configuration.provider=gcp \
  --set configuration.backupStorageLocation.name=default \
  --set configuration.backupStorageLocation.bucket=my-velero-backups \
  --set configuration.backupStorageLocation.config.region=us-central1 \
  --set credentials.secretContents.cloud=<(gcloud auth application-default print-access-token)
```

Create a backup schedule.

```bash
velero schedule create daily-backup \
  --schedule="0 2 * * *" \
  --include-namespaces="default,prod" \
  --exclude-resources="secrets"
```

### 8.2 Disaster Recovery

- Store backups in a separate GCS bucket with lifecycle rules.
- Keep a copy of the cluster configuration (`gcloud container clusters get-credentials`).
- Test restore in a staging environment.

---

## 9. Cost Optimization

| Strategy | Command / Action |
|----------|------------------|
| Use preemptible nodes for batch workloads | `--preemptible` flag in node pool |
| Enable autoscaling | `--enable-autoscaling` and set min/max nodes |
| Use custom machine types | `--machine-type=e2-standard-4` |
| Turn off unused clusters | `gcloud container clusters delete my-gke-cluster` |
| Enable Cloud Billing export to BigQuery | `gcloud beta billing budgets create --display-name="GKE Budget" --budget-filter="service==Kubernetes Engine" --amount=1000` |

---

## 10. Maintenance Checklist

1. **Upgrade cluster**  
   ```bash
   gcloud container clusters upgrade my-gke-cluster \
     --master
   ```

2. **Upgrade node pools**  
   ```bash
   gcloud container node-pools upgrade default-pool \
     --cluster=my-gke-cluster
   ```

3. **Review IAM policies** monthly.

4. **Rotate secrets** quarterly.

5. **Validate backups** by performing a test restore.

---

## 11. References

- [Google Kubernetes Engine Documentation](https://cloud.google.com/kubernetes-engine/docs)
- [GKE Best Practices](https://cloud.google.com/kubernetes-engine/docs/best-practices)
- [Google Cloud IAM](https://cloud.google.com/iam/docs)
- [Cloud Logging](https://cloud.google.com/logging)
- [Cloud Monitoring](https://cloud.google.com/monitoring)
- [Velero Backup](https://velero.io/docs/)
- [Calico Network Policies](https://docs.projectcalico.org/)

---