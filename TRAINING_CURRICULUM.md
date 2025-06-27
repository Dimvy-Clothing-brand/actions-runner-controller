# Training Curriculum: GitHub Actions & Self-Hosted Runners Mastery

## 🎯 Course Overview

**Duration**: 2 days (16 hours)  
**Target Audience**: DevOps Engineers, Site Reliability Engineers, Platform Engineers  
**Prerequisites**: Basic Kubernetes and Git knowledge  
**Format**: Hands-on workshop with real-world scenarios  

## 📚 Day 1: GitHub Actions Fundamentals

### Module 1: Introduction and Setup (2 hours)
**Learning Objectives:**
- Understand GitHub Actions architecture
- Set up development environment
- Create first workflow

**Hands-on Activities:**
```yaml
# Workshop repository setup
- Fork actions-runner-controller repository
- Set up local development environment
- Create first "Hello World" workflow
- Explore GitHub Actions marketplace
```

**Labs:**
1. Create a basic CI workflow for Go application
2. Add branch protection rules
3. Implement workflow dispatch triggers

### Module 2: Advanced Workflow Design (2 hours)
**Learning Objectives:**
- Master workflow syntax and features
- Implement conditional logic
- Use matrix strategies

**Hands-on Activities:**
```yaml
# Advanced workflow features
- Multi-stage deployments
- Conditional job execution
- Matrix builds for multiple environments
- Workflow dependencies and artifacts
```

**Labs:**
1. Build multi-environment deployment pipeline
2. Implement approval gates for production
3. Create reusable workflow templates

### Module 3: Security and Secrets Management (2 hours)
**Learning Objectives:**
- Secure workflow practices
- Secrets and environment management
- OIDC and identity federation

**Hands-on Activities:**
```yaml
# Security implementations
- Environment-specific secrets
- OIDC configuration for cloud providers
- Security scanning integration
- Dependency vulnerability checks
```

**Labs:**
1. Configure AWS OIDC authentication
2. Implement security scanning workflow
3. Set up environment protection rules

### Module 4: Cost Optimization and Performance (2 hours)
**Learning Objectives:**
- Understand GitHub Actions billing
- Optimize workflow performance
- Reduce action minutes usage

**Hands-on Activities:**
```yaml
# Optimization techniques
- Caching strategies
- Parallel job execution
- Workflow optimization
- Cost monitoring and reporting
```

**Labs:**
1. Implement effective caching strategies
2. Optimize build times by 50%
3. Create cost monitoring dashboard

## 📚 Day 2: Self-Hosted Runners Deep Dive

### Module 5: Self-Hosted Runner Architecture (2 hours)
**Learning Objectives:**
- Understand runner architecture
- Compare hosted vs self-hosted options
- Plan runner infrastructure

**Hands-on Activities:**
```yaml
# Architecture planning
- Runner sizing and capacity planning
- Network and security considerations
- High availability design
- Monitoring and observability setup
```

**Labs:**
1. Design runner architecture for enterprise
2. Create capacity planning spreadsheet
3. Network security assessment

### Module 6: Actions Runner Controller Installation (2 hours)
**Learning Objectives:**
- Install and configure Actions Runner Controller
- Set up Kubernetes infrastructure
- Configure RBAC and security

**Hands-on Activities:**
```bash
# Installation process
kubectl apply -f cert-manager.yaml
helm install arc actions-runner-controller/actions-runner-controller
kubectl apply -f runner-deployment.yaml
```

**Labs:**
1. Install controller in Kubernetes cluster
2. Configure GitHub authentication
3. Deploy first runner pool

### Module 7: Advanced Runner Configuration (2 hours)
**Learning Objectives:**
- Configure runner pools and scaling
- Implement advanced features
- Troubleshoot common issues

**Hands-on Activities:**
```yaml
# Advanced configurations
- Auto-scaling setup
- Custom runner images
- Volume mounts and persistent storage
- Resource limits and requests
```

**Labs:**
1. Configure horizontal runner autoscaler
2. Build custom runner image with tools
3. Set up persistent workspace volumes

### Module 8: Monitoring, Troubleshooting & Best Practices (2 hours)
**Learning Objectives:**
- Monitor runner health and performance
- Troubleshoot common issues
- Implement best practices

**Hands-on Activities:**
```yaml
# Monitoring setup
- Prometheus metrics collection
- Grafana dashboard creation
- Alerting configuration
- Log aggregation and analysis
```

**Labs:**
1. Create comprehensive monitoring dashboard
2. Set up alerting for runner failures
3. Implement log aggregation with ELK stack

## 🛠 Hands-On Project: Complete Implementation

### Final Project: Enterprise CI/CD Pipeline
**Scenario**: Migrate a company from Jenkins to GitHub Actions with self-hosted runners

**Requirements:**
- Multi-environment deployment (dev, staging, production)
- Security scanning and compliance
- Cost optimization
- Monitoring and alerting
- Documentation and runbooks

**Deliverables:**
1. Complete GitHub Actions workflow suite
2. Self-hosted runner infrastructure
3. Monitoring and alerting setup
4. Cost analysis and optimization report
5. Migration runbook and documentation

## 📋 Workshop Materials

### Pre-Workshop Setup
```bash
# Participant requirements
- GitHub account with admin access to test repository
- Kubernetes cluster access (provided or local kind cluster)
- kubectl and helm installed locally
- Code editor (VS Code recommended)
```

### Provided Resources
- Workshop repository with starter code
- Kubernetes cluster access for hands-on labs
- Sample applications for testing
- Pre-configured monitoring stack
- Documentation templates

## 🎯 Learning Outcomes

By the end of this workshop, participants will be able to:

### Technical Skills
- [ ] Design and implement complex GitHub Actions workflows
- [ ] Install and configure Actions Runner Controller
- [ ] Set up auto-scaling runner infrastructure
- [ ] Implement security best practices
- [ ] Monitor and troubleshoot runner deployments
- [ ] Optimize costs and performance

### Business Skills
- [ ] Calculate ROI of self-hosted runners
- [ ] Present migration plans to stakeholders
- [ ] Create documentation and runbooks
- [ ] Develop maintenance and support procedures

## 📊 Assessment and Certification

### Practical Assessment (2 hours)
- Individual hands-on project
- Real-world scenario implementation
- Troubleshooting exercise
- Presentation of solution

### Certification Requirements
- Complete all hands-on labs
- Pass practical assessment (80% minimum)
- Submit final project implementation
- Peer review and feedback session

### Certificate
"GitHub Actions & Self-Hosted Runners Specialist"
- Verifiable digital certificate
- LinkedIn skill badge
- Continuing education credits (where applicable)

## 🚀 Follow-Up Resources

### Post-Workshop Support
- 30-day Slack channel access for questions
- Monthly virtual office hours
- Resource sharing and updates
- Job placement assistance network

### Advanced Training Paths
1. **Advanced Kubernetes for CI/CD** (1 day)
2. **Security and Compliance in DevOps** (1 day)
3. **Multi-Cloud CI/CD Strategies** (2 days)
4. **DevOps Leadership and Team Building** (1 day)

### Community Building
- Alumni network access
- Quarterly virtual meetups
- Annual conference discounts
- Mentorship program participation

## 💰 Workshop Pricing

### Corporate Training
- **On-site training**: $3,000/day + travel expenses
- **Virtual training**: $2,500/day
- **Materials and setup**: $500 per participant
- **Follow-up support**: $1,000/month (optional)

### Public Workshops
- **Early bird**: $899 per person
- **Regular price**: $1,199 per person
- **Group discount**: 20% off for 5+ participants
- **Includes**: All materials, certificate, 30-day support

### Enterprise Packages
- **Complete package**: $15,000 for up to 20 participants
- **Includes**: Customized curriculum, on-site delivery, 90-day support
- **Add-ons**: Implementation consulting, ongoing mentorship

This training curriculum leverages your Actions Runner Controller expertise to create a comprehensive, valuable learning experience that commands premium pricing in the market!
