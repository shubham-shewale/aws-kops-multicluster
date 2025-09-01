# KOps Multi-Cluster Deployment Runbook

## Overview
This runbook provides step-by-step instructions for deploying and managing kOps-based Kubernetes clusters using Terraform.

## Prerequisites

### Required Tools
- Terraform >= 1.8.0
- AWS CLI configured with appropriate permissions
- kubectl
- kOps CLI
- Helm CLI

### Required Permissions
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:*",
        "iam:*",
        "s3:*",
        "route53:*",
        "elasticloadbalancing:*"
      ],
      "Resource": "*"
    }
  ]
}
```

## Deployment Steps

### 1. Environment Setup

#### Clone Repository
```bash
git clone <repository-url>
cd aws-kops-multicluster
```

#### Configure Environment Variables
```bash
export AWS_REGION=us-east-1
export TF_VAR_region=us-east-1
export TF_VAR_cluster_a_name="prod-cluster-a.example.com"
export TF_VAR_cluster_b_name="prod-cluster-b.example.com"
```

#### Initialize Terraform
```bash
terraform init
```

### 2. Plan Deployment

#### Review Configuration
```bash
terraform plan -var-file=environments/prod.tfvars
```

#### Validate Configuration
```bash
terraform validate
```

### 3. Deploy Infrastructure

#### Apply Configuration
```bash
terraform apply -var-file=environments/prod.tfvars
```

#### Monitor Deployment Progress
```bash
# Monitor Terraform logs
tail -f terraform.log

# Check AWS resources
aws ec2 describe-vpcs --region us-east-1
aws ec2 describe-subnets --region us-east-1
```

### 4. Verify Deployment

#### Check Cluster Status
```bash
# Export kubeconfig for cluster A
kops export kubecfg --name ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Verify cluster A
kubectl --kubeconfig ~/.kube/cluster-a.config get nodes
kubectl --kubeconfig ~/.kube/cluster-a.config get pods --all-namespaces

# Export kubeconfig for cluster B
kops export kubecfg --name ${CLUSTER_B_NAME} --state s3://${S3_BUCKET}

# Verify cluster B
kubectl --kubeconfig ~/.kube/cluster-b.config get nodes
kubectl --kubeconfig ~/.kube/cluster-b.config get pods --all-namespaces
```

#### Test Cross-Cluster Communication
```bash
# Test service discovery
kubectl --kubeconfig ~/.kube/cluster-a.config run test-pod --image=busybox --rm -it -- sh
# Inside pod: wget -qO- service-b.prod.internal

kubectl --kubeconfig ~/.kube/cluster-b.config run test-pod --image=busybox --rm -it -- sh
# Inside pod: wget -qO- service-a.prod.internal
```

## Operational Procedures

### Scaling Clusters

#### Scale Cluster A
```bash
# Update Terraform variables
export TF_VAR_cluster_a_node_count=3

# Apply changes
terraform apply -var-file=environments/prod.tfvars

# Verify scaling
kubectl --kubeconfig ~/.kube/cluster-a.config get nodes
```

#### Scale Cluster B
```bash
# Update Terraform variables
export TF_VAR_cluster_b_node_count=5

# Apply changes
terraform apply -var-file=environments/prod.tfvars

# Verify scaling
kubectl --kubeconfig ~/.kube/cluster-b.config get nodes
```

### Updating Kubernetes Version

#### Update Cluster A
```bash
# Update kOps cluster spec
kops edit cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Update Kubernetes version in spec
# Change: kubernetesVersion: "1.28.0"

# Update cluster
kops update cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET} --yes

# Rolling update
kops rolling-update cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET} --yes
```

### Managing Helm Releases

#### Update Ingress Nginx
```bash
# Update Helm release
helm upgrade ingress-nginx ingress-nginx/ingress-nginx \
  --kubeconfig ~/.kube/cluster-a.config \
  --namespace ingress-nginx \
  --version 4.7.0
```

#### Update External DNS
```bash
# Update Helm release
helm upgrade external-dns external-dns/external-dns \
  --kubeconfig ~/.kube/cluster-a.config \
  --namespace external-dns \
  --version 1.13.0
```

## Monitoring and Troubleshooting

### Health Checks

#### Cluster Health
```bash
# Check cluster status
kops validate cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Check node status
kubectl --kubeconfig ~/.kube/cluster-a.config get nodes
kubectl --kubeconfig ~/.kube/cluster-a.config describe nodes
```

#### Service Health
```bash
# Check service status
kubectl --kubeconfig ~/.kube/cluster-a.config get svc --all-namespaces
kubectl --kubeconfig ~/.kube/cluster-a.config get ingress --all-namespaces
```

### Common Issues and Solutions

#### Issue: Cluster Creation Fails
```bash
# Check AWS limits
aws service-quotas get-service-quota \
  --service-code ec2 \
  --quota-code L-1216C47A \
  --region us-east-1

# Check IAM permissions
aws sts get-caller-identity

# Check S3 bucket
aws s3 ls s3://${S3_BUCKET}
```

#### Issue: Nodes Not Joining Cluster
```bash
# Check instance status
aws ec2 describe-instances \
  --filters "Name=tag:KubernetesCluster,Values=${CLUSTER_A_NAME}" \
  --region us-east-1

# Check security groups
aws ec2 describe-security-groups \
  --group-names kops-${CLUSTER_A_NAME}-node \
  --region us-east-1
```

#### Issue: DNS Resolution Fails
```bash
# Check Route53 zones
aws route53 list-hosted-zones

# Check DNS records
aws route53 list-resource-record-sets \
  --hosted-zone-id ${ZONE_ID}

# Test DNS resolution
nslookup service-a.prod.internal
```

## Rollback Procedures

### Emergency Rollback
```bash
# Revert Terraform changes
terraform plan -destroy -var-file=environments/prod.tfvars
terraform destroy -var-file=environments/prod.tfvars
```

### Partial Rollback
```bash
# Rollback specific resources
terraform state list
terraform state rm module.helm.helm_release.external_dns_a
terraform apply -var-file=environments/prod.tfvars
```

## Maintenance Tasks

### Regular Maintenance
```bash
# Update kOps
kops upgrade cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Update kubeconfig
kops export kubecfg ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Rotate certificates
kops update cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}
```

### Backup Procedures
```bash
# Backup cluster state
aws s3 cp s3://${S3_BUCKET} ./backup/ --recursive

# Backup etcd (if needed)
kubectl --kubeconfig ~/.kube/cluster-a.config get pods -n kube-system
```

## Security Considerations

### Access Control
- Rotate AWS credentials regularly
- Use IAM roles instead of access keys
- Implement least privilege principles
- Enable MFA for all accounts

### Network Security
- Regularly update security groups
- Monitor VPC flow logs
- Implement network ACLs
- Use VPC endpoints for AWS services

### Compliance
- Regular security scans
- Audit trail monitoring
- Compliance reporting
- Incident response procedures