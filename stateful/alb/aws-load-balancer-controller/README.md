# AWS Load Balancer Controller (Project Guide)

This chart is used as-is from this repository path:

- `stateful/alb/aws-load-balancer-controller`

For this project, IAM is managed by Terraform and ALB is the only supported ingress path.

## Deployment Flow

1. Provision EKS and IAM IRSA role for ALB controller:
   - `terraform/2-eks.tf`
   - `terraform/3-alb-irsa.tf`
2. Verify Terraform output:
   - `terraform output alb_controller_role_arn`
3. Ensure `values.yaml` points to the same role ARN:
   - `stateful/alb/aws-load-balancer-controller/values.yaml`
4. Install CRDs:
   - `kubectl apply -f stateful/alb/aws-load-balancer-controller/crds/crds.yaml`
5. Install/upgrade controller:
   - `helm upgrade --install aws-load-balancer-controller -n kube-system --create-namespace stateful/alb/aws-load-balancer-controller -f stateful/alb/aws-load-balancer-controller/values.yaml`
6. Apply ingress:
   - `kubectl apply -f stateful/alb/ing.yaml`

## Verify

- `kubectl get pods -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller`
- `kubectl get ingress`

## Uninstall

- `helm uninstall aws-load-balancer-controller -n kube-system`
- `kubectl delete -f stateful/alb/ing.yaml`

## Notes

- Do not use manual IAM policy creation in this repository; use Terraform only.
- Keep ALB controller chart and image versions aligned during upgrades.
