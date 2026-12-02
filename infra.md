# Infrastructure Overview

## Google Cloud Project
- Project ID: my-gcp-project
- Billing enabled

## Network
- VPC network named k8s-vpc
- Subnet per region
- Private Google Access enabled

## IAM
- Service account for GKE control plane
- Assigned roles: Kubernetes Engine Admin, Compute Network Admin, Service Account User

## GKE Cluster
- Regional cluster in us-central1
- Node pools: default pool with n1-standard-2, autoscaling enabled
- Workload Identity enabled

## Add‑ons
- Cloud Logging and Monitoring
- Horizontal pod autoscaler
- Ingress using GCE L7 load balancer

## Storage
- Cloud Filestore for persistent volumes
- Cloud SQL for relational databases

## CI/CD
- Cloud Build triggers for automated builds
- Artifact Registry for container images

## Security
- Binary Authorization enabled
- Shielded GKE nodes
- Network policies enforced

## Monitoring and Alerting
- Stackdriver dashboards for cluster health
- Alert policies for node health, pod restarts, and resource usage

## Cost Management
- Budgets and alerts configured
- Committed use discounts applied to VM instances

## Deployment Steps
1. Create VPC and subnets
2. Enable required APIs: Compute, Container, IAM, Cloud Resource Manager
3. Create service account and assign necessary roles
4. Deploy GKE cluster with the desired configuration
5. Configure node pools and enable autoscaling
6. Install add‑ons via gcloud or kubectl
7. Set up CI/CD pipelines with Cloud Build and Artifact Registry
8. Apply network policies and security controls
9. Monitor the environment and optimize resources as needed