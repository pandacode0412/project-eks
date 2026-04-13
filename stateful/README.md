# Traditional Kubernetes (Stateful) Deployment Guide

## 🏗️ Overview

Thư mục này chứa cấu hình triển khai application dạng truyền thống (Kubernetes Stateful) với duy nhất phương án routing:
- **ALB (AWS Application Load Balancer)**

## 🚦 Deployment Flow

1. Đảm bảo hạ tầng và các service core đã sẵn sàng ([terraform/README.md](../terraform/README.md), [kafka/README.md](../kafka/README.md), [mysql/README.md](../mysql/README.md), [redis/README.md](../redis/README.md))
2. Triển khai routing bằng [ALB](alb/README.md)
3. Deploy các application service (xem [services/](services/))

## 📚 Related Documentation
- [Terraform README](../terraform/README.md)
- [Kafka README](../kafka/README.md)
- [MySQL README](../mysql/README.md)
- [Redis README](../redis/README.md)
- [ALB README](alb/README.md)
- [Services](services/)

## Tổng quan luồng triển khai

1. **Triển khai các dịch vụ stateful (MySQL, Redis, Kafka, Zookeeper,...)**
2. **Triển khai các microservices ứng dụng (API Gateway, Frontend, Identity, Notification, Order, Product)**
3. **Expose hệ thống ra ngoài bằng AWS ALB Ingress Controller**

---

## 1. Chuẩn bị

- Đảm bảo đã cài đặt `kubectl` và kết nối tới cluster Kubernetes.
- Đảm bảo đã có quyền truy cập AWS (nếu dùng ALB).
- Các file cấu hình đã được chuẩn bị sẵn trong các thư mục con.

---

## 2. Triển khai dịch vụ stateful & ứng dụng

Chạy script sau để triển khai toàn bộ dịch vụ:

```bash
cd serivces
./deploy_services.sh
```

- Script sẽ tự động deploy MySQL, Redis, và các microservice ứng dụng.
- Có thể deploy từng phần riêng lẻ với các flag: `--mysql-only`, `--redis-only`, `--apps-only`.

### **Lưu ý sau khi triển khai MySQL:**

Sau khi MySQL pod đã chạy, cần exec vào pod và nhập dữ liệu phân quyền truy cập:

```bash
kubectl get pods | grep mysql
kubectl exec -it <mysql-pod-name> -- bash
mysql -u root -p
```

Sau đó, chọn database `javatechie` và copy nội dung trong file `serivces/mysql/url_access.sql` vào MySQL shell:

```sql
USE javatechie;
-- Copy nội dung file url_access.sql vào đây, ví dụ:
INSERT INTO url_access (role, url)
    SELECT 'ALLOW_URL', '/auth,/ws'
        WHERE NOT EXISTS (SELECT 1 FROM url_access WHERE role = 'ALLOW_URL');
INSERT INTO url_access (role, url)
    SELECT 'ADMIN', '/users,/product,/orders'
        WHERE NOT EXISTS (SELECT 1 FROM url_access WHERE role = 'ADMIN');
INSERT INTO url_access (role, url)
    SELECT 'USER', '/orders,/product'
        WHERE NOT EXISTS (SELECT 1 FROM url_access WHERE role = 'USER');
```

---

## 3. Expose hệ thống ra ngoài

### Expose bằng AWS ALB Ingress Controller

**Luồng triển khai:**
1. Cài đặt ALB Ingress Controller (nếu chưa có).
2. Tạo IAM policy + IAM role cho ALB Controller bằng Terraform (xem `terraform/3-alb-irsa.tf`).
3. Áp dụng manifest Ingress để expose service (file: `alb/ing.yaml`).

**Các bước thực hiện:**

```bash
# 1. Tạo IAM policy + IAM role IRSA cho ALB Controller
cd ../terraform
terraform init
terraform apply
terraform output alb_controller_role_arn

# 2. Áp dụng manifest Ingress
kubectl apply -f ../stateful/alb/ing.yaml
```

- Sau khi apply, ALB sẽ tự động tạo Load Balancer và route traffic tới các service backend.
- Kiểm tra địa chỉ ALB bằng lệnh:
  ```bash
  kubectl get ingress
  ```
- Truy cập hệ thống qua DNS của ALB.

---

## 4. Kiểm tra trạng thái hệ thống

Sau khi triển khai, kiểm tra trạng thái các pod, service, statefulset:

```bash
kubectl get pods
kubectl get svc
kubectl get statefulsets
```

---

## 5. Một số lưu ý

- Các file cấu hình đã được chuẩn bị sẵn, chỉ cần chạy đúng các bước trên.
- Nếu cần xóa toàn bộ resource, sử dụng các lệnh `kubectl delete -f ...` tương ứng hoặc script cleanup nếu có.
- Đảm bảo DNS/host trỏ đúng về địa chỉ public của ALB.

---

## 6. Tài liệu tham khảo

- [AWS ALB Ingress Controller](https://kubernetes-sigs.github.io/aws-load-balancer-controller/latest/)


