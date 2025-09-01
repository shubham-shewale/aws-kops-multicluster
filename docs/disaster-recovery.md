# Disaster Recovery Procedures for kOps Multi-Cluster

## Overview
This document outlines disaster recovery procedures for the kOps-based multi-cluster Kubernetes environment.

## Recovery Time Objectives (RTO) and Recovery Point Objectives (RPO)

### Primary Cluster (Cluster A)
- **RTO**: 4 hours
- **RPO**: 1 hour
- **Criticality**: High

### Secondary Cluster (Cluster B)
- **RTO**: 8 hours
- **RPO**: 4 hours
- **Criticality**: Medium

## Backup Strategy

### Automated Backups

#### S3 State Backup
```bash
# Daily backup of Terraform state
aws s3 sync s3://${S3_BUCKET} s3://${BACKUP_BUCKET}/terraform-state/$(date +%Y-%m-%d)/

# Weekly backup retention
aws s3api list-objects-v2 --bucket ${BACKUP_BUCKET} --prefix terraform-state/ | \
  jq -r '.Contents[]?.Key' | \
  grep -E 'terraform-state/[0-9]{4}-[0-9]{2}-[0-9]{2}' | \
  sort | \
  head -n -7 | \
  xargs -I {} aws s3 rm s3://${BACKUP_BUCKET}/{}
```

#### etcd Backup
```bash
# Backup etcd data
kubectl --kubeconfig ~/.kube/cluster-a.config exec -n kube-system etcd-cluster-a-master-0 -- \
  etcdctl snapshot save /tmp/etcd-backup.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Upload to S3
kubectl --kubeconfig ~/.kube/cluster-a.config cp kube-system/etcd-cluster-a-master-0:/tmp/etcd-backup.db \
  s3://${BACKUP_BUCKET}/etcd-backup/$(date +%Y-%m-%d)/etcd-backup.db
```

#### Application Data Backup
```bash
# Backup persistent volumes
kubectl --kubeconfig ~/.kube/cluster-a.config get pvc --all-namespaces -o json | \
  jq -r '.items[] | select(.spec.storageClassName != "gp2") | .metadata.name + " " + .metadata.namespace' | \
  while read pvc namespace; do
    velero backup create ${namespace}-${pvc}-$(date +%Y%m%d) \
      --include-namespaces ${namespace} \
      --selector app=${pvc}
  done
```

### Manual Backup Procedures

#### Cluster Configuration Backup
```bash
# Export cluster configurations
kops get cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET} -o yaml > cluster-a-config-$(date +%Y%m%d).yaml
kops get cluster ${CLUSTER_B_NAME} --state s3://${S3_BUCKET} -o yaml > cluster-b-config-$(date +%Y%m%d).yaml

# Backup instance groups
kops get ig --name ${CLUSTER_A_NAME} --state s3://${S3_BUCKET} -o yaml > ig-a-$(date +%Y%m%d).yaml
kops get ig --name ${CLUSTER_B_NAME} --state s3://${S3_BUCKET} -o yaml > ig-b-$(date +%Y%m%d).yaml
```

## Disaster Scenarios and Recovery Procedures

### Scenario 1: Complete Cluster Failure

#### Detection
```bash
# Check cluster health
kops validate cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Check node status
kubectl --kubeconfig ~/.kube/cluster-a.config get nodes

# Check control plane
kubectl --kubeconfig ~/.kube/cluster-a.config get pods -n kube-system
```

#### Recovery Steps
```bash
# 1. Restore from backup
aws s3 cp s3://${BACKUP_BUCKET}/terraform-state/latest/ ./terraform-state-backup/ --recursive

# 2. Recreate infrastructure
terraform init
terraform apply -var-file=environments/prod.tfvars

# 3. Restore etcd data
kubectl --kubeconfig ~/.kube/cluster-a.config exec -n kube-system etcd-cluster-a-master-0 -- \
  etcdctl snapshot restore /tmp/etcd-backup.db \
  --data-dir=/var/lib/etcd-restore \
  --name etcd-cluster-a-master-0 \
  --initial-cluster etcd-cluster-a-master-0=https://etcd-cluster-a-master-0:2380 \
  --initial-advertise-peer-urls https://etcd-cluster-a-master-0:2380

# 4. Restore applications
velero restore create restore-$(date +%Y%m%d) \
  --from-backup latest-backup \
  --include-namespaces production
```

### Scenario 2: Single Node Failure

#### Detection
```bash
# Check node status
kubectl --kubeconfig ~/.kube/cluster-a.config get nodes

# Check pod distribution
kubectl --kubeconfig ~/.kube/cluster-a.config get pods -o wide --all-namespaces
```

#### Recovery Steps
```bash
# 1. Identify failed node
FAILED_NODE=$(kubectl --kubeconfig ~/.kube/cluster-a.config get nodes \
  --field-selector spec.unschedulable=false \
  --selector node.kubernetes.io/instance-type!=m5.large \
  -o jsonpath='{.items[0].metadata.name}')

# 2. Drain the node
kubectl --kubeconfig ~/.kube/cluster-a.config drain ${FAILED_NODE} --ignore-daemonsets --delete-emptydir-data

# 3. Terminate the instance (will be replaced by ASG)
aws ec2 terminate-instances --instance-ids ${INSTANCE_ID}

# 4. Verify replacement
kubectl --kubeconfig ~/.kube/cluster-a.config get nodes
```

### Scenario 3: Network Partition

#### Detection
```bash
# Check VPC connectivity
aws ec2 describe-vpcs --vpc-ids ${VPC_A_ID} ${VPC_B_ID}

# Check peering connection
aws ec2 describe-vpc-peering-connections --vpc-peering-connection-ids ${PEERING_ID}

# Test cross-cluster communication
kubectl --kubeconfig ~/.kube/cluster-a.config run test-pod --image=busybox --rm -it -- \
  wget -qO- service-b.prod.internal
```

#### Recovery Steps
```bash
# 1. Check peering connection status
aws ec2 describe-vpc-peering-connections \
  --vpc-peering-connection-ids ${PEERING_ID} \
  --query 'VpcPeeringConnections[0].Status'

# 2. Recreate peering if failed
aws ec2 delete-vpc-peering-connection --vpc-peering-connection-id ${PEERING_ID}
terraform apply -var-file=environments/prod.tfvars

# 3. Update route tables
aws ec2 create-route \
  --route-table-id ${RT_A_ID} \
  --destination-cidr-block ${VPC_B_CIDR} \
  --vpc-peering-connection-id ${NEW_PEERING_ID}
```

### Scenario 4: DNS Failure

#### Detection
```bash
# Check Route53 health
aws route53 get-health-check-status --health-check-id ${HEALTH_CHECK_ID}

# Test DNS resolution
nslookup service-a.prod.internal
nslookup service-b.prod.internal

# Check external-dns pods
kubectl --kubeconfig ~/.kube/cluster-a.config get pods -n external-dns
```

#### Recovery Steps
```bash
# 1. Check Route53 zone
aws route53 list-hosted-zones

# 2. Verify zone records
aws route53 list-resource-record-sets --hosted-zone-id ${ZONE_ID}

# 3. Restart external-dns
kubectl --kubeconfig ~/.kube/cluster-a.config rollout restart deployment external-dns -n external-dns
kubectl --kubeconfig ~/.kube/cluster-b.config rollout restart deployment external-dns -n external-dns

# 4. Recreate zone if corrupted
terraform taint aws_route53_zone.private
terraform apply -var-file=environments/prod.tfvars
```

## Failover Procedures

### Automatic Failover
```bash
# Update DNS to point to secondary cluster
aws route53 change-resource-record-sets \
  --hosted-zone-id ${ZONE_ID} \
  --change-batch '{
    "Changes": [{
      "Action": "UPSERT",
      "ResourceRecordSet": {
        "Name": "*.prod.internal",
        "Type": "CNAME",
        "TTL": 60,
        "ResourceRecords": [{"Value": "'${CLUSTER_B_ELB}'"}]
      }
    }]
  }'
```

### Manual Failover
```bash
# 1. Scale up secondary cluster
kops edit ig nodes --name ${CLUSTER_B_NAME} --state s3://${S3_BUCKET}
# Update minSize and maxSize

kops update cluster ${CLUSTER_B_NAME} --state s3://${S3_BUCKET} --yes
kops rolling-update cluster ${CLUSTER_B_NAME} --state s3://${S3_BUCKET} --yes

# 2. Sync data to secondary
velero backup create failover-backup-$(date +%Y%m%d)
velero restore create failover-restore-$(date +%Y%m%d) --from-backup failover-backup-$(date +%Y%m%d)

# 3. Update DNS
# (Use automatic failover script above)

# 4. Update application configurations
kubectl --kubeconfig ~/.kube/cluster-b.config patch configmap app-config \
  -n production \
  --type merge \
  -p '{"data":{"cluster":"secondary"}}'
```

## Testing and Validation

### Recovery Testing
```bash
# Test cluster recreation
terraform destroy -var-file=environments/prod.tfvars
terraform apply -var-file=environments/prod.tfvars

# Validate cluster health
kops validate cluster ${CLUSTER_A_NAME} --state s3://${S3_BUCKET}

# Test application functionality
kubectl --kubeconfig ~/.kube/cluster-a.config run test-app --image=nginx --port=80
kubectl --kubeconfig ~/.kube/cluster-a.config expose pod test-app --port=80 --target-port=80
```

### Backup Validation
```bash
# Test backup integrity
aws s3 ls s3://${BACKUP_BUCKET}/terraform-state/
aws s3 ls s3://${BACKUP_BUCKET}/etcd-backup/

# Test restore procedure
terraform init
terraform state pull > backup.tfstate
terraform state push backup.tfstate
```

## Communication Plan

### During Incident
1. **Immediate Response**: Notify SRE team via Slack/Phone
2. **Status Updates**: Every 30 minutes via incident channel
3. **Stakeholder Communication**: Hourly updates for critical incidents

### Post-Incident
1. **Root Cause Analysis**: Within 24 hours
2. **Lessons Learned**: Within 72 hours
3. **Preventive Measures**: Within 1 week

## Contact Information

### Emergency Contacts
- **Primary SRE**: @sre-primary (Phone: +1-XXX-XXX-XXXX)
- **Secondary SRE**: @sre-secondary (Phone: +1-XXX-XXX-XXXX)
- **Infrastructure Lead**: @infra-lead (Phone: +1-XXX-XXX-XXXX)

### Escalation Matrix
- **Level 1**: SRE Team
- **Level 2**: Infrastructure Lead (if Level 1 unavailable)
- **Level 3**: CTO (for critical business impact)

## Continuous Improvement

### Regular Reviews
- **Monthly**: Review backup success/failure rates
- **Quarterly**: Test disaster recovery procedures
- **Annually**: Update RTO/RPO objectives based on business requirements

### Metrics to Monitor
- Backup success rate (>99%)
- Recovery time actual vs. target
- Data loss during recovery (< RPO)
- Mean time to recovery