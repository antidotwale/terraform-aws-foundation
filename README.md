# terraform-aws-foundation

Terraform AWS base: a VPC module and remote state in S3 with native locking.

> Personal lab project. Built in my own AWS account for learning and practice. It is not work I did for any employer or client.

## What is built

Two Terraform stacks.

1. `bootstrap/` creates the S3 bucket that holds Terraform state. It keeps its own state locally, because the bucket cannot store state before it exists.
2. `envs/lab/` uses that bucket as its backend and builds the network through `modules/vpc/`.

The VPC module creates 13 resources in us-east-1:

- One VPC, 10.20.0.0/16, with DNS support and DNS hostnames on.
- One internet gateway.
- Two public subnets (10.20.0.0/24 and 10.20.1.0/24) and two private subnets (10.20.10.0/24 and 10.20.11.0/24), spread across us-east-1a and us-east-1b.
- A public route table with a default route to the internet gateway, and a private route table with no routes beyond the local one. Four route table associations.
- A default security group with every rule removed.

The state bucket has versioning enabled, AES256 server side encryption, all four public access block settings on, and a bucket policy that denies any request not using TLS. Locking uses `use_lockfile = true`, which keeps a lock file next to the state in the same bucket. There is no DynamoDB table. This needs Terraform 1.10 or newer.

## Design choices

- No NAT gateway. The private subnets cannot reach the internet. I chose this to avoid the hourly NAT cost. A private workload that needs outbound access would need one added.
- The default security group is managed and left with no rules, so nothing can use it by accident.
- AWS creates a main route table for every VPC. It holds only the local route and Terraform does not manage it, which is why the evidence shows three route tables and the plan shows 13 resources.
- The backend block cannot use variables, so the bucket name is written into `envs/lab/versions.tf`.
- The AWS provider is pinned to `~> 6.0` and the lock files are committed.
- Every apply and destroy ran from a saved plan whose summary I checked first.

## Evidence

- `evidence/01-bootstrap-state-bucket.txt`: the state bucket after apply. Resource list, versioning, encryption, public access block, bucket policy, and a clean plan.
- `evidence/02-vpc-lab.txt`: the lab VPC after apply. Resource list, the four subnets, the route tables, the default security group with empty ingress and egress, and a clean plan.
- `evidence/03-vpc-lab-destroyed.txt`: after destroy. Empty state list, no VPC tagged for this project in AWS, and the empty state file still in the bucket.

## Status

- [x] State bucket built
- [x] VPC module built and applied
- [x] Documented in `evidence/`
- [x] Lab VPC destroyed
- [ ] Cost checked against a real bill
- [ ] Least privilege IAM roles
- [ ] Plan and apply workflow in GitHub Actions

The state bucket still exists. Only the lab VPC was destroyed.

## How to run it

You need Terraform 1.10 or newer and AWS credentials for a non production account.

```bash
cd bootstrap
terraform init
terraform plan -var="state_bucket_name=<your globally unique bucket name>" -out=tfplan
terraform apply tfplan
```

Put that bucket name in the `backend "s3"` block in `envs/lab/versions.tf`, then:

```bash
cd ../envs/lab
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

To tear the lab down:

```bash
terraform plan -destroy -out=destroy.tfplan
terraform apply destroy.tfplan
```

Plan files and tfvars are ignored by git and must never be committed.
