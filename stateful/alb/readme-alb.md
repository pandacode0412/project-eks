# AWS ALB on EKS (AWS Load Balancer Controller) — Hướng dẫn chạy theo repo này

Tài liệu này hướng dẫn cài **AWS Load Balancer Controller** và tạo **ALB Ingress** cho các service trong thư mục `stateful/services/`.

## Điều kiện trước khi chạy

- Bạn đã deploy EKS bằng Terraform và đã cấu hình kubeconfig:

```bash
aws eks update-kubeconfig --region us-east-1 --name phuceks
kubectl cluster-info
```

- Có công cụ: `kubectl`, `helm`, `awscli` (và có AWS credentials hợp lệ).

## Tổng quan các file trong repo

- **Helm chart controller**: `stateful/alb/aws-load-balancer-controller/`
- **Values đã cấu hình sẵn**: `stateful/alb/aws-load-balancer-controller/values.yaml`
  - `clusterName: phuceks`
  - `serviceAccount.annotations.eks.amazonaws.com/role-arn: arn:aws:iam::115228050885:role/aws-load-balancer-controller-Role`
- **Ingress mẫu**: `stateful/alb/ing.yaml`
  - Host:
    - `test.onefirefly.click` → `frontend-service:80`
    - `api.onefirefly.click` → `api-gateway:8080` và `/ws` → `notification-service:8083`

## Bước 1 — Tạo IAM Policy + IAM Role (IRSA) bằng Terraform

Repository đã được cấu hình Terraform để tự tạo:

- IAM Policy: `AWSLoadBalancerControllerIAMPolicy`
- IAM Role: `aws-load-balancer-controller-Role`
- Trust policy: tự map đúng OIDC provider của EKS và service account `kube-system/aws-load-balancer-controller`

Chạy tại thư mục `terraform/`:

```bash
terraform init
terraform apply
terraform output alb_controller_role_arn
```

Kết quả `alb_controller_role_arn` phải khớp ARN được khai báo trong `stateful/alb/aws-load-balancer-controller/values.yaml`.

## Bước 2 — Cài AWS Load Balancer Controller (dùng chart trong repo)

### 2.1. Cài CRDs

```bash
kubectl apply -f stateful/alb/aws-load-balancer-controller/crds/crds.yaml
```

### 2.2. Cài controller bằng Helm

```bash
helm upgrade --install aws-load-balancer-controller \
  -n kube-system --create-namespace \
  stateful/alb/aws-load-balancer-controller \
  -f stateful/alb/aws-load-balancer-controller/values.yaml
```

### 2.3. Kiểm tra controller đã chạy

```bash
kubectl get pods -n kube-system | grep -i load-balancer-controller
kubectl get ingressclass
```

## Bước 3 — Deploy application services và tạo ALB Ingress

### 3.1. Deploy các service app

Bạn cần deploy các service để `Ingress` có backend hợp lệ (`frontend-service`, `api-gateway`, `notification-service`).

Trong repo, chúng nằm ở `stateful/services/` (xem `stateful/README.md` để deploy theo script hoặc apply manifest).

### 3.2. Apply Ingress để controller tạo ALB

```bash
kubectl apply -f stateful/alb/ing.yaml
kubectl get ingress
```

Khi ALB được tạo xong, cột `ADDRESS` sẽ hiện DNS name của ALB.

## Bước 4 — Trỏ DNS domain vào ALB

Ingress đang dùng 2 host:

- `test.onefirefly.click`
- `api.onefirefly.click`

Bạn cần tạo bản ghi DNS (CNAME hoặc ALIAS) trỏ 2 domain này về DNS name của ALB (lấy ở `kubectl get ingress`).

## Troubleshooting nhanh

### 1) Ingress không ra `ADDRESS`

Chạy:

```bash
kubectl describe ingress stateful-ingress
kubectl logs -n kube-system deploy/aws-load-balancer-controller --tail=200
```

Nguyên nhân hay gặp:

- IRSA/IAM role thiếu quyền hoặc trust policy sai
- Chưa có OIDC provider của cluster
- Backend service chưa tồn tại / sai port

### 2) Backend trả 503 / target unhealthy

Kiểm tra service endpoints:

```bash
kubectl get svc frontend-service api-gateway notification-service
kubectl get endpoints frontend-service api-gateway notification-service
kubectl get pods -o wide
```

### 3) Dọn ALB / Ingress

Repo có script:

```bash
cd stateful/alb
./uninstall_alb.sh
```

Hoặc xóa riêng ingress:

```bash
kubectl delete -f stateful/alb/ing.yaml
```
