# ALB-based Application Deployment Guide

## 🚦 Deployment Flow

**Deploy application after core services (Kafka, MySQL, Redis) are ready!**

1. Ensure EKS cluster and core services are ready ([terraform/README.md](../../terraform/README.md), [kafka/README.md](../../kafka/README.md), [mysql/README.md](../../mysql/README.md), [redis/README.md](../../redis/README.md))
2. Provision IAM policy and IRSA role using Terraform (`terraform/3-alb-irsa.tf`)
3. Deploy application services (see ../services/)
4. Apply Ingress configuration (ing.yaml)

## 📚 Related Documentation
- [Terraform README](../../terraform/README.md)
- [Kafka README](../../kafka/README.md)
- [MySQL README](../../mysql/README.md)
- [Redis README](../../redis/README.md)


## ℹ️ Install
- Run Terraform and get role ARN: `terraform output alb_controller_role_arn`
- helm repo add eks https://aws.github.io/eks-charts
- helm repo update eks
- helm pull eks/aws-load-balancer-controller --version 1.13.0 --untar
- config:
serviceAccount:
  # Specifies whether a service account should be created
  create: true
  # Annotations to add to the service account
  annotations: 
    eks.amazonaws.com/role-arn: <role-arn>
clusterName: <your-cluster-name>

## ℹ️ Note
- This is the standard method for exposing stateful services in this project.