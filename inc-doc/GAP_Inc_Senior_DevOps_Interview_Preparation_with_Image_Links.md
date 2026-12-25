# GAP Inc. – Senior DevOps Engineer Interview Preparation

**Interview round:** Technical + Scenario-Based  
**Coverage:** AWS | Kubernetes | Terraform | Jenkins | GitHub Actions | Docker | DevSecOps

> This Markdown edition preserves the interview-preparation content from the Word document and adds Mermaid diagrams for the key architecture and delivery flows. The original Word document did not contain embedded image files; the diagrams below are editable text-based visuals that render in Mermaid-compatible Markdown viewers.

## Visual 1 – End-to-end AWS DevOps architecture

```mermaid
flowchart LR
  Dev[Developer] --> Git[GitHub repository]
  Git --> CI[GitHub Actions / Jenkins]
  CI --> Test[Build, tests, quality and security scans]
  Test --> Docker[Build versioned Docker image]
  Docker --> ECR[Amazon ECR]
  ECR --> Deploy[ArgoCD / Helm / kubectl]
  Deploy --> K8s[Kubernetes workloads on AWS]
  K8s --> Ingress[Ingress + AWS Load Balancer Controller]
  Ingress --> ALB[Application Load Balancer]
  DNS[Route 53] --> ALB
  User[Application user] --> DNS
  K8s --> Obs[Metrics, logs and traces]
  CI --> Gate[Approval / deployment protection]
  Gate --> Deploy
```

## Visual 2 – Kubernetes request path

```mermaid
flowchart TD
  Client[Client / browser] --> DNS[Route 53 DNS]
  DNS --> ALB[AWS Application Load Balancer]
  ALB --> Ingress[Kubernetes Ingress]
  Ingress --> Service[Kubernetes Service]
  Service --> Pod1[Ready application Pod]
  Service --> Pod2[Ready application Pod]
  Pod1 --> App[Application container]
  Pod2 --> App
```

## Visual 3 – CI/CD and GitOps flow

```mermaid
flowchart TD
  A[Code commit / pull request] --> B[Build and unit tests]
  B --> C[Code quality + SAST + SCA + secret scan]
  C --> D[Docker image build]
  D --> E[Container image scan]
  E --> F[Push immutable image to ECR]
  F --> G[Update deployment manifest in Git]
  G --> H[ArgoCD detects desired-state change]
  H --> I[Deploy to Kubernetes]
  I --> J[Readiness, rollout and smoke-test validation]
  J --> K{Healthy?}
  K -->|Yes| L[Release complete]
  K -->|No| M[Rollback / incident process]
```

## Visual 4 – Production incident troubleshooting path

```mermaid
flowchart TD
  A[Alert: application unavailable] --> B[Confirm user impact and scope]
  B --> C[Check ALB listener and target health]
  C --> D[Check Ingress and backend Service]
  D --> E[Check Service endpoints and Pod readiness]
  E --> F[Inspect Pod events and application logs]
  F --> G[Check ports, probes, IAM and network rules]
  G --> H[Mitigate safely: rollback or restore dependency]
  H --> I[Verify service and communicate status]
  I --> J[Root cause analysis and prevention]
```

---

GAP Inc.

Senior DevOps Engineer

Technical + Scenario-Based Interview Preparation

Detailed answers • Real-time examples • Troubleshooting commands • Mock interview

AWS | Kubernetes | Terraform | Jenkins | GitHub Actions | Docker | ArgoCD | DevSecOps

## How to use this guide

Use these answers as a preparation framework, not as a script to memorize. Explain the objective, design, implementation, validation and lessons learned. For every example, distinguish professional production work from personal lab work.

- For incidents, explain impact, evidence gathering, isolation, mitigation, validation and root cause.
- Use measurable results only when you can substantiate them.
- Do not claim that a tool alone guarantees security, high availability or zero downtime.
- Adapt examples to the actual responsibilities and tools used in your project.
## 1. Tell me about yourself

Suggested 90–120 second introduction:

```bash
I have around five years of experience in IT, primarily focusing on DevOps and DevSecOps engineering, following approximately ten years of experience in the academic field as an Assistant Professor. Currently, I am working as a Tech Lead in DevOps at L&T Technology Services, supporting the Philips client. My technical experience includes AWS, Kubernetes, Docker, Terraform, Jenkins, GitHub Actions, Azure DevOps and CI/CD automation.

I have worked on CI/CD pipeline development, infrastructure provisioning using Terraform, containerization, Kubernetes deployments, and migration of source control and build pipelines from platforms such as TFVC, GitLab and TeamCity to GitHub. I also have hands-on experience building Kubernetes infrastructure using kubeadm on AWS, integrating AWS Load Balancer Controller, deploying applications through ArgoCD, and configuring application access through AWS Application Load Balancers.

I focus on automation, infrastructure reliability, security integration, deployment optimization and production troubleshooting. I am also pursuing a PhD in Computer Science, with research interests in Generative AI. I am looking for a Senior DevOps Engineer opportunity where I can contribute to cloud infrastructure, DevSecOps automation, Kubernetes platforms and reliable CI/CD engineering.
```

## 2. AWS – Senior-level technical questions

### Q1. Explain the AWS infrastructure architecture you have implemented.

A representative architecture includes a VPC, public and private subnets, EC2 instances for Kubernetes control-plane and worker nodes, IAM roles, ECR, an Application Load Balancer and Route 53.

1. Developers push code to GitHub.
1. GitHub Actions builds and tests the application.
1. Docker packages the application into a container image.
1. The pipeline pushes a versioned image to Amazon ECR.
1. Kubernetes deploys the application using manifests or Helm; ArgoCD can reconcile desired state from Git.
1. AWS Load Balancer Controller configures an ALB for Kubernetes Ingress.
1. Route 53 maps the application domain to the ALB.
1. Users access the application through the domain.
Interview tip: Explain which components were used in your actual implementation and which are part of a proposed production design.

### Q2. What is the difference between ALB and NLB?

ALB operates at Layer 7 and supports HTTP/HTTPS-aware host- and path-based routing. NLB operates at Layer 4 and supports TCP, UDP and TLS traffic, with use cases involving high performance and static IP requirements. ALB is commonly suitable for web applications and APIs; NLB is suitable for network-level traffic.

| Feature | ALB | NLB |
| --- | --- | --- |
| Layer | Layer 7 | Layer 4 |
| Protocols | HTTP / HTTPS | TCP / UDP / TLS |
| Routing | Host/path rules | Network-level |
| Use | Web apps and APIs | High-performance network traffic |

### Q3. How do you troubleshoot HTTP 503 from an ALB?

I identify whether the problem is in the ALB listener, target group, Kubernetes Service, Pod readiness, application or network path.

```bash
kubectl get ingress -A
kubectl get svc -A
kubectl get endpoints -A
kubectl get pods -o wide
kubectl describe ingress <ingress-name>
kubectl get events -A
```

1. Inspect ALB listener rules and target-group health.
1. Verify Kubernetes Service selectors and endpoints.
1. Check Pod readiness, container ports and application health endpoint.
1. Verify target type, target port and health-check path.
1. Check security groups, network ACLs and routing.
1. Review recent deployments and application logs.
Interview tip: Hands-on lab example: An ALB returned 503. Investigation identified missing Kubernetes providerID information on worker nodes, affecting AWS target registration. After correcting node metadata and verifying target health, the application returned HTTP 200.

### Q4. How do IAM roles work with EC2?

An IAM role provides temporary credentials to an EC2 instance through its instance profile. Applications can use these credentials without storing long-lived access keys. For example, an instance pulling images from ECR needs the required ECR permissions. Apply least privilege and audit access.

### Q5. How do you secure AWS infrastructure?

- Apply least-privilege IAM policies and use roles rather than long-lived credentials.
- Place internal workloads in private subnets where appropriate.
- Restrict security-group rules.
- Encrypt data at rest and in transit.
- Use AWS Secrets Manager or an approved secret store.
- Enable CloudTrail and appropriate audit logging.
- Monitor with CloudWatch and actionable alerts.
- Scan images and dependencies, patch systems and review access.
## 3. Kubernetes – Core and troubleshooting

### Q6. Explain Kubernetes architecture.

The control plane manages cluster state and scheduling; worker nodes run workloads. API Server receives and validates requests. Scheduler selects nodes for unscheduled Pods. Controller Manager runs reconciliation controllers. etcd stores cluster data. Kubelet ensures assigned Pods are running. The container runtime runs containers. kube-proxy commonly implements Service networking rules, depending on the cluster networking implementation. Deployments create ReplicaSets and Pods; the scheduler assigns Pods and kubelet starts them.

### Q7. What is CrashLoopBackOff and how do you troubleshoot it?

CrashLoopBackOff indicates a container repeatedly exits and Kubernetes delays subsequent restart attempts.

- Application startup failure or unhandled exception.
- Incorrect command or entrypoint.
- Missing configuration or environment variables.
- Dependency or database connectivity failure.
- Permission problems.
- Out-of-memory termination or resource constraints.
```bash
kubectl get pods
kubectl describe pod <pod-name>
kubectl logs <pod-name>
kubectl logs <pod-name> --previous
kubectl get events --sort-by=.metadata.creationTimestamp
```

Inspect previous container logs and Pod events first. Identify whether the cause is application, configuration, dependency, permission or resource related. Do not repeatedly restart without identifying the cause.

### Q8. Explain liveness, readiness and startup probes.

Liveness determines whether a container should be restarted. Readiness determines whether a Pod should receive Service traffic. Startup gives slow-starting applications time to initialize before liveness and readiness checks take effect.

```bash
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  periodSeconds: 10

readinessProbe:
  httpGet:
    path: /health
    port: 8080
  periodSeconds: 5

startupProbe:
  httpGet:
    path: /health
    port: 8080
  periodSeconds: 10
  failureThreshold: 15
```

For an application needing around 90 seconds to start, configure a startup probe with a suitable threshold and period. Set probe paths and thresholds based on actual application behavior.

### Q9. Difference between Deployment, StatefulSet and DaemonSet.

A Deployment manages replicated, generally stateless Pods. A StatefulSet manages Pods requiring stable identities and often persistent storage. A DaemonSet ensures a Pod runs on each eligible node.

| Resource | Purpose | Example |
| --- | --- | --- |
| Deployment | Stateless replicated workloads | Web/API app |
| StatefulSet | Stable identity and storage | Stateful database |
| DaemonSet | Pod on each eligible node | Logging agent |

### Q10. A Pod is Running, but the application is not accessible. How do you troubleshoot?

Running does not prove that the application is healthy or reachable.

```bash
kubectl get pods -o wide
kubectl get svc
kubectl get endpoints
kubectl describe svc <service-name>
kubectl get ingress
kubectl describe ingress <ingress-name>
```

1. Confirm the application listens on the expected interface and port.
1. Check containerPort and Service targetPort.
1. Verify Service selectors match Pod labels.
1. Confirm Service endpoints exist.
1. Check Ingress rules and backend Service.
1. Check ALB target health and health-check settings.
1. Review security groups, routes and network policies.
### Q11. How do you perform zero-downtime deployments?

Use rolling updates, enough replica capacity, correct readiness probes and rollout validation. A rolling-update strategy alone does not guarantee zero downtime; application readiness, capacity, traffic handling and backward-compatible changes matter.

```bash
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxSurge: 1
    maxUnavailable: 0

kubectl rollout status deployment/myapp
kubectl rollout history deployment/myapp
kubectl rollout undo deployment/myapp
```

1. Build and publish a uniquely versioned image.
1. Update the Deployment image.
1. Allow new Pods to pass readiness checks.
1. Confirm rollout status and application health.
1. Terminate old Pods as rollout progresses.
1. Roll back if validation fails and rollback is safe.
Consider PodDisruptionBudgets, capacity, graceful shutdown, connection draining and database schema compatibility.

### Q12. What happens when a Kubernetes worker node goes down?

The control plane detects missed heartbeats and may mark the node NotReady. Depending on node health, tolerations and eviction timing, controllers may reschedule affected Pods onto healthy nodes if capacity and scheduling requirements permit. Check kubectl get nodes, kubectl describe node, Pod placement and events. Also inspect the EC2 instance, kubelet, container runtime, networking, disk and memory pressure. Stateful workloads need additional care for storage attachment and data recovery.

## 4. Terraform – Infrastructure as Code

### Q13. Explain the Terraform workflow.

Terraform describes desired infrastructure in configuration files. The workflow is:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
terraform state list
```

Init downloads providers and configures the backend. Validate checks configuration. Plan previews proposed changes. Apply executes approved changes. State commands inspect Terraform resource tracking.

### Q14. What is Terraform state and why is it important?

Terraform state maps Terraform resource addresses to real infrastructure objects and stores attributes needed for planning. For teams, use a remote backend such as S3 with versioning, encryption, restricted IAM access and a supported locking approach. Confirm the locking mechanism supported by the Terraform version and backend configuration. If state is lost, recover a known-good backup or object version first. If recovery is impossible, reconcile resources and carefully import them before further changes.

### Q15. Difference between count and for_each.

count creates instances indexed by numbers; for_each creates instances keyed by map keys or set values. for_each is useful when resource identity should remain associated with meaningful keys.

```bash
resource "aws_instance" "worker" {
  count         = 2
  ami           = var.ami_id
  instance_type = "t3.small"
}

resource "aws_instance" "named_worker" {
  for_each      = toset(["worker1", "worker2"])
  ami           = var.ami_id
  instance_type = "t3.small"
  tags = { Name = each.key }
}
```

Removing an element from a count-indexed list can shift indexes and cause changes. for_each can provide more stable identity when keyed appropriately.

### Q16. How do you manage Dev, QA and Production environments?

Use reusable modules and environment-specific configuration. Each environment supplies its own variables and should have appropriately isolated state and access controls.

```bash
terraform/
  modules/vpc/
  modules/ec2/
  modules/iam/
  environments/dev/
  environments/qa/
  environments/prod/
```

Reuse modules with different instance sizes, network settings, scaling values and policies. Production changes need stronger approvals and access controls.

### Q17. Terraform plan wants to destroy or replace a production EC2 instance. What do you do?

1. Do not apply until the reason is understood.
1. Inspect the plan and identify the attribute forcing replacement.
1. Check code, variables, provider and module changes.
1. Compare state with actual AWS configuration.
1. Assess dependencies and impact.
1. Correct the configuration or plan a controlled replacement.
1. Obtain required production approval.
```bash
terraform plan
terraform state show aws_instance.master
terraform show
```

Use prevent_destroy only when appropriate; it does not replace careful plan review.

### Q18. How do you handle Terraform drift?

Drift occurs when actual infrastructure changes outside Terraform-managed configuration or differs from recorded state. Use terraform plan -refresh-only to identify differences. Determine whether a manual change is approved; then update Terraform configuration to reflect intended state or revert the manual change through Terraform. Review the plan before applying.

```bash
terraform plan -refresh-only
```

## 5. Jenkins and GitHub Actions – CI/CD

### Q19. Explain your end-to-end CI/CD pipeline.

1. Developer pushes code or opens a pull request in GitHub.
1. Pipeline checks out source and restores dependencies.
1. Build and unit tests run.
1. SonarQube or equivalent performs configured code-quality analysis.
1. SAST, SCA and secret scanning run as appropriate.
1. Docker builds an immutable, versioned image.
1. Image scanning runs before publication or promotion.
1. Image is pushed to Amazon ECR.
1. Deployment occurs through Helm, kubectl or ArgoCD GitOps.
1. Rollout, readiness and application health are verified.
Production deployments should include approval gates, notifications, traceable artifacts and tested rollback.

### Q20. Difference between Jenkins and GitHub Actions.

Jenkins is a flexible automation server often operated by the organization. GitHub Actions integrates with GitHub events and supports GitHub-hosted or self-hosted runners. Choose based on existing investment, integrations, governance, runner requirements, operational overhead and cost.

| Feature | Jenkins | GitHub Actions |
| --- | --- | --- |
| Hosting | Usually self-managed | Hosted or self-hosted runners |
| Configuration | Jenkinsfile / pipeline DSL | YAML workflows |
| Extensibility | Plugins | Actions and reusable workflows |
| Maintenance | Server and plugin upkeep | Less infrastructure upkeep with hosted runners |
| Integration | Broad enterprise integrations | Native GitHub integration |

### Q21. How do you migrate Jenkins pipelines to GitHub Actions?

1. Inventory Jenkins jobs, shared libraries, agents, credentials and dependencies.
1. Map build, test, scan, publish and deploy stages.
1. Design workflows, reusable workflows or composite actions.
1. Configure runners, permissions, secrets and environment protection.
1. Run both pipelines in parallel and compare outputs.
1. Validate artifacts, approvals, notifications and rollback.
1. Migrate in phases and decommission old jobs after acceptance.
Review security, runner isolation, concurrency, artifact retention and deployment governance; do not just translate syntax.

### Q22. How do you manage secrets in GitHub Actions?

Use repository, organization or environment secrets according to scope. For AWS, prefer OIDC federation so GitHub Actions assumes a narrowly scoped IAM role using short-lived credentials instead of storing long-lived AWS keys.

```bash
permissions:
  id-token: write
  contents: read

steps:
  - name: Configure AWS credentials
    uses: aws-actions/configure-aws-credentials@v4
    with:
      role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
      aws-region: us-east-1
```

Restrict the AWS role trust policy to the intended repository, branch or environment. Pin third-party actions to reviewed versions or immutable commit SHAs according to policy.

### Q23. How do you implement production approval in GitHub Actions?

Use GitHub Environments and configure required reviewers and deployment protection rules for production.

```bash
jobs:
  deploy-prod:
    environment: production
    runs-on: ubuntu-latest
    steps:
      - name: Deploy application
        run: ./deploy.sh
```

The environment configuration itself must contain the required reviewer and protection settings.

### Q24. A pipeline fails intermittently. How do you troubleshoot?

- Runner availability, disk, CPU and memory.
- Network connectivity and external service availability.
- Authentication, token expiry and permissions.
- Dependency repository or artifact availability.
- Concurrent executions and shared-resource conflicts.
- Timeouts, rate limits and flaky tests.
Use controlled retries with backoff only for transient failures. Retries should not hide deterministic build, test or configuration problems.

## 6. Docker – Advanced questions

### Q25. What is a multi-stage Docker build?

A multi-stage build uses one stage to compile or publish an application and a separate, smaller stage for runtime. Build tools and intermediate files are excluded from the final image unless needed.

```bash
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY . .
RUN dotnet publish -c Release -o /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:8.0
WORKDIR /app
COPY --from=build /app/publish .
ENTRYPOINT [dotnet, MyApp.dll]
```

Benefits include smaller runtime images, fewer unnecessary packages and a reduced attack surface. Ensure runtime and framework versions are compatible.

### Q26. How do you optimize Docker image size?

- Use multi-stage builds.
- Choose minimal, trusted compatible base images.
- Use .dockerignore to exclude source-control data and unnecessary build output.
- Avoid unnecessary packages.
- Remove temporary files in the layer where they are created.
- Pin and regularly update base-image versions.
- Scan images and remove unused dependencies.
```bash
.git
.vscode
bin
obj
*.log
```

### Q27. A container exits immediately after starting. What do you check?

```bash
docker ps -a
docker logs <container-id>
docker inspect <container-id>
docker events
```

Check application logs, exit code, entrypoint, CMD, environment variables, mounted files, permissions and dependency connectivity. A container stops when its main process exits; identify why that process terminated.

## 7. DevSecOps – Security questions

### Q28. How do you integrate security into CI/CD?

- Source: secret scanning and secure coding checks.
- Pull request: SAST and code-quality gates.
- Dependencies: SCA and license checks.
- Build: trusted inputs and controlled build permissions.
- Container: image vulnerability scanning and base-image controls.
- Deployment: IAM, RBAC, admission policies and approval gates.
- Runtime: monitoring, audit logs and incident response.
Define severity thresholds, exception approvals, remediation ownership and evidence retention.

### Q29. Difference between SAST, DAST and SCA.

SAST analyzes source code or compiled artifacts without requiring a running application. DAST tests a running application from the outside. SCA identifies third-party components and known vulnerabilities or license issues in dependencies.

| Type | Purpose | Example |
| --- | --- | --- |
| SAST | Static source-code analysis | SonarQube security analysis or dedicated SAST tools |
| DAST | Tests a running application | OWASP ZAP |
| SCA | Analyzes third-party dependencies | Snyk, Dependabot or equivalent |

### Q30. What if a critical vulnerability is found in a production Docker image?

1. Identify the image digest, affected package and deployed workloads.
1. Assess severity, exploitability, exposure and reachability.
1. Identify a patched version or safe alternative.
1. Rebuild from a trusted base and run tests and scans.
1. Deploy through the approved process, or follow incident containment procedures if exploitation is suspected.
1. Verify deployed image digest and application health.
1. Record remediation evidence and prevent recurrence.
Prioritize using severity, exploitability, exposure and business impact while meeting organizational policy.

### Q31. How do you prevent secrets from being committed to Git?

- Enable secret scanning and push protection where available.
- Use pre-commit checks and CI scanning.
- Store secrets in an approved secret manager or protected CI/CD store.
- Use OIDC and short-lived credentials where supported.
- Restrict repository access and protect branches.
- Educate developers about secret handling.
If a secret is committed, revoke or rotate it immediately and investigate possible use. Removing it from the latest commit does not make an exposed credential safe.

## 8. Real-time scenario-based questions

### Scenario 1. Kubernetes application returns HTTP 503 in production.

Determine whether the failure is at the ALB, target group, Kubernetes Service, Pod or application layer.

```bash
kubectl get ingress -A
kubectl get svc -A
kubectl get endpoints -A
kubectl get pods -o wide
kubectl get events -A
```

1. Check ALB listener rules and target health.
1. Check Service endpoints and selectors.
1. Check Pod readiness and application logs.
1. Validate health-check path and target port.
1. Check network connectivity and security groups.
1. Review recent deployment and configuration changes.
1. If a recent release caused the issue, consider a controlled rollback.
### Scenario 2. Terraform accidentally destroys a production resource.

Stop further infrastructure changes and assess impact. Review Terraform execution logs, state history, backups, CloudTrail events and dependencies. Restore the resource or data using the approved recovery procedure. Introduce preventive controls such as protected state, backups, plan review, production approvals, restricted permissions and lifecycle protection where appropriate.

### Scenario 3. Application works in Dev but fails in Production.

Compare configuration, secrets, infrastructure, Kubernetes namespace and Service settings, resource limits, dependencies, DNS, IAM permissions, security policies, image digest, runtime version and feature flags. Promote the same immutable image between environments where possible, while supplying environment-specific configuration separately.

### Scenario 4. Deployment succeeds, but application response time increases.

```bash
kubectl top nodes
kubectl top pods -A
kubectl get pods -o wide
kubectl logs <pod-name>
```

- CPU and memory usage, throttling and OOM events.
- Database query latency and connection-pool saturation.
- API response times and error rates.
- Network latency and dependency performance.
- Application logs and distributed traces.
Compare with the pre-deployment baseline. If the release is causing significant user impact, roll back if safe while continuing root-cause analysis.

### Scenario 5. One Kubernetes node is NotReady.

```bash
kubectl get nodes
kubectl describe node <node-name>
sudo systemctl status kubelet
sudo systemctl status containerd
sudo journalctl -u kubelet -n 100
sudo journalctl -u containerd -n 100
```

Investigate EC2 health, disk and memory pressure, network connectivity, kubelet, container runtime, certificates and API-server connectivity. Recover the node and verify workload health.

### Scenario 6. GitHub Actions succeeds, but Kubernetes uses the old image.

1. Confirm the new image was built and pushed to the intended ECR repository.
1. Check the Deployment references the new tag or digest.
1. Check whether a mutable tag such as latest is reused.
1. Verify imagePullPolicy and registry credentials.
1. Confirm the correct cluster, context and namespace were targeted.
1. Inspect rollout and the image actually running in each Pod.
```bash
kubectl describe deployment myapp
kubectl get pods -o wide
kubectl describe pod <pod-name>
kubectl rollout history deployment/myapp
```

Prefer unique tags such as commit SHA or release version and, where appropriate, deploy by immutable image digest.

### Scenario 7. How do you recover from a failed production deployment?

1. Assess customer impact and communicate through the incident process.
1. Identify failed release and last known good version.
1. Check whether rollback is safe, including database and API compatibility.
1. Roll back using the approved deployment mechanism.
1. Verify application health, traffic and key business functions.
1. Perform root-cause analysis and document preventive actions.
```bash
kubectl rollout undo deployment/myapp
kubectl rollout status deployment/myapp
```

A code rollback may not be sufficient if a database migration is incompatible. Design schema changes for backward compatibility and define recovery steps before deployment.

## 9. Advanced senior-level topics

### Q32. How do you design a highly available Kubernetes architecture on AWS?

- Use multiple Availability Zones.
- Run multiple worker nodes and distribute replicas across failure domains.
- Use ALB or NLB according to protocol and routing needs.
- Use topology spread constraints or Pod anti-affinity.
- Configure readiness, liveness and startup probes appropriately.
- Plan cluster and workload scaling.
- Use persistent storage with backup and recovery.
- Monitor cluster, node and application health.
- For self-managed control planes, design control-plane and etcd high availability and backup.
For a new AWS production platform, evaluate EKS against the operational cost and responsibility of managing Kubernetes yourself.

### Q33. How do you implement GitOps?

GitOps treats Git as the source of truth for declarative application and infrastructure configuration. ArgoCD compares desired state in Git with the live Kubernetes cluster and can synchronize differences.

1. Developer commits application changes.
1. CI builds, tests and pushes a versioned image.
1. A controlled process updates the image reference in the deployment repository.
1. ArgoCD detects the Git change.
1. ArgoCD synchronizes the cluster according to configured policy.
1. Application health and sync status are monitored.
```bash
kubectl get applications -n argocd
argocd app get dotnet-app1
argocd app sync dotnet-app1
```

CI builds and validates artifacts; GitOps CD reconciles the cluster to desired configuration. Explain whether synchronization is automatic or manually approved.

### Q34. How do you implement monitoring and observability?

Observability combines metrics, logs and traces. Metrics show resource utilization, latency, traffic and errors; logs capture application and infrastructure events; traces show request flow across services. Example tools include Prometheus, Grafana, CloudWatch, Loki, OpenTelemetry, Tempo and Jaeger. Create actionable alerts for availability, error rates, latency, CPU, memory, restarts and infrastructure health.

| Pillar | Purpose | Example tools |
| --- | --- | --- |
| Metrics | Utilization, latency, traffic and errors | Prometheus, Grafana, CloudWatch |
| Logs | Application and infrastructure events | Loki, CloudWatch Logs |
| Traces | Request flow across services | OpenTelemetry, Tempo, Jaeger |

### Q35. How do you handle disaster recovery?

Agree on Recovery Time Objective (RTO) and Recovery Point Objective (RPO). RTO is the target time to restore service; RPO is the maximum acceptable data loss measured in time.

- Use Infrastructure as Code to rebuild infrastructure consistently.
- Back up critical data and configuration.
- Define database recovery and restore procedures.
- Ensure required container images and artifacts remain available.
- Document dependencies, access and recovery ownership.
- Test restoration and failover regularly.
- Review results and update the runbook.
A backup is not a proven recovery capability until restoration has been tested.

### Q36. How do you improve CI/CD pipeline performance?

- Run independent tests and checks in parallel.
- Cache dependencies and Docker layers safely.
- Use reusable workflows and shared actions.
- Avoid unnecessary builds through path filters and change detection.
- Optimize test execution and separate fast feedback from longer tests.
- Use appropriately sized runners.
- Measure duration, queue time and failure rate before and after changes.
## 10. Technical Lead and behavioral questions

| Question | What your answer should demonstrate |
| --- | --- |
| How do you handle a production incident? | Ownership, prioritization, evidence-based diagnosis and communication |
| How do you mentor junior engineers? | Coaching, code reviews, documentation and delegation |
| How do you handle conflicting priorities? | Risk-based decisions and stakeholder alignment |
| How do you handle failed deployments? | Safe mitigation, validation and learning |
| How do you manage technical debt? | Impact assessment, prioritization and planned remediation |
| How do you introduce automation? | Repeatability, reduced manual effort and measurable value |
| How do you handle vulnerabilities? | Risk assessment, remediation and evidence |
| How do you communicate with developers? | Collaboration, clarity and shared ownership |

## Q37. Describe a challenging project you worked on.

Suggested example based on the hands-on AWS Kubernetes lab:

I implemented a Kubernetes-based application deployment architecture on AWS using kubeadm. I provisioned EC2 infrastructure using Terraform, configured the Kubernetes control plane and worker nodes, deployed applications through ArgoCD, and integrated AWS Load Balancer Controller.

Initially, the ALB returned HTTP 503 because target registration and node metadata were not configured correctly. I investigated the Kubernetes node configuration, identified missing providerID information, corrected it, and verified target health. I then configured Route 53 with a custom domain and validated application access through HTTP 200.

This project strengthened my practical understanding of AWS networking, Kubernetes, IAM, load balancing, GitOps and application deployment.

Important: Present this as a hands-on lab project unless the same work was performed in a professional production environment.

## 11. Additional topics to revise

| Technology | Topics to revise |
| --- | --- |
| Linux | Processes, permissions, systemd, disk, memory and networking |
| Git | Merge, rebase, cherry-pick, reset and conflict resolution |
| Shell scripting | Loops, conditions, functions, exit codes and error handling |
| Python | Lists, dictionaries, API calls, JSON and automation |
| Networking | DNS, TCP/IP, TLS, HTTP, ports, routing and troubleshooting |
| Helm | Charts, templates, values, upgrades and rollback |
| Ansible | Inventory, playbooks, roles, variables and idempotency |
| Security | OWASP, IAM, RBAC, vulnerability management and secrets |
| Databases | Connectivity, backup, restore and connection pooling |

## 12. Interview preparation checklist

- [ ] Explain your end-to-end DevOps architecture without looking at notes.
- [ ] Explain AWS VPC, subnet, route table, NAT Gateway and Internet Gateway.
- [ ] Troubleshoot ALB 503 and unhealthy target groups.
- [ ] Explain Kubernetes architecture and Pod lifecycle.
- [ ] Troubleshoot CrashLoopBackOff and ImagePullBackOff.
- [ ] Explain Kubernetes networking and Services.
- [ ] Write a Terraform module and explain remote state.
- [ ] Explain Terraform drift and state recovery.
- [ ] Write a GitHub Actions workflow for Docker and ECR.
- [ ] Explain Jenkins-to-GitHub-Actions migration.
- [ ] Explain Docker multi-stage builds.
- [ ] Explain SAST, DAST, SCA and container scanning.
- [ ] Explain ArgoCD GitOps deployment.
- [ ] Explain production rollback and disaster recovery.
- [ ] Prepare three genuine project or incident examples.
- [ ] Prepare your leadership and project introduction.
## 13. Mock interview – Question 1

## Design a complete AWS DevOps architecture

You have been asked to design a production-grade application deployment architecture using AWS, Terraform, GitHub Actions, Docker and Kubernetes. Explain the complete flow from developer code commit to production deployment.

Your answer should cover:

- AWS infrastructure and network design.
- Terraform provisioning and state management.
- CI/CD pipeline stages and approvals.
- Docker image creation and ECR publishing.
- Kubernetes deployment and health checks.
- ALB, target groups and Route 53.
- Security, secrets, monitoring and rollback.
Practice response structure:

1. Start with a high-level architecture and explain the request flow.
1. Explain the infrastructure and how Terraform provisions it.
1. Explain how code is built, tested, scanned and packaged.
1. Explain how the image is published and deployed.
1. Explain traffic routing, health checks and DNS.
1. Finish with security controls, observability, availability and recovery.
## Final interview reminders

- Be honest about the boundary between professional client work and personal lab work.
- Use STAR for behavioral questions: Situation, Task, Action and Result.
- For technical incidents, explain evidence gathered before describing the fix.
- Do not claim zero downtime, high availability or security solely because a tool is present; explain configuration and validation.
- When asked something you do not know, explain how you would investigate it safely.
---

## Notes on diagrams and images

- The source Word document contained no embedded photographs or raster diagrams to extract.
- Four Mermaid diagrams have been added above. They render as visuals in GitHub, GitLab and many Markdown editors that support Mermaid.
- If your Markdown viewer does not support Mermaid, the diagram source remains visible and can be rendered using a Mermaid-compatible editor.


---

## Original images shared in ChatGPT

The four image links below were supplied after the original Markdown document was created. They are included here as clickable references to the original ChatGPT-hosted images.

> **Note:** These are ChatGPT image-share pages, not direct image-file URLs. Markdown cannot reliably display them as inline images from these page links. To embed the actual image pixels in this document (so they also work offline or in a GitHub repository), the image files themselves must be uploaded or downloaded and placed alongside this `.md` file.
# DevOps and Kubernetes Architecture Diagrams

## 1. Argo CD – GitOps Workflow
![Argo CD GitOps Workflow](4c.jpeg)

## 2. DevSecOps CI/CD Pipeline Overview
![DevSecOps CI/CD Pipeline](3c.jpeg)

## 3. Kubernetes Architecture
![Kubernetes Architecture](2c.jpeg)

## 4. AWS EKS Architecture
![AWS EKS Architecture](1c.jpeg)