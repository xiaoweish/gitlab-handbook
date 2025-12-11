---
title: "Deployment Workflow"
---

## GitLab Deployment Workflow

The following diagram illustrates the complete deployment workflow from developer commit to production deployment on GitLab.com and self-managed releases.

```mermaid
graph TB
    subgraph "Developer Workflow"
        A[Developer commits to feature branch] --> B[Create Merge Request]
        B --> C[CI/CD Pipeline runs]
        C --> D[Code Review & Approval]
        D --> E[Merge to main branch]
    end
    
    subgraph "GitLab.com Deployment Path"
        E --> F[Deployer Pipeline Triggered]
        
        F --> G[Deploy to Staging Canary<br/>gstg-cny]
        F -.Parallel.-> H[Deploy to Staging Ref<br/>gstg-ref<br/>Sandbox Testing]
        
        G --> I[Full Tests (non-blocking)<br/>gstg-cny]
        G --> J[Smoke Tests target Main Stage (blocking)<br/>gstg-cny]
        G --> K[Smoke Tests target Canary Stage (blocking)<br/>gstg-cny]
        I --> J[Deploy to Production Canary<br/>gprd-cny]
        
        J --> K[Smoke Tests target Main Stage<br/>gstg-cny]
        J --> L[Smoke Tests target Canary Stage<br/>gstg-cny]
        K --> L[Wait Period<br/>30 minutes]
        
        L --> M[Manual Promotion]
        
        M --> N[Deploy to Staging<br/>gstg]
        M --> O[Baking Period<br/>30 minutes]
        
        N --> P[E2E Tests<br/>gstg]
        
        O --> S[Production Checks]
        S --> T[Deploy to Production<br/>gprd]
        
        T --> U[Live on GitLab.com]
    end
    
    subgraph "Self-Managed Release Path"
        E --> V[Merged to main branch]
        V --> W[Monthly release cycle<br/>3rd Thursday of month]
        W --> X[Create stable branch<br/>e.g., 17-2-stable-ee]
        X --> Y[Tag version<br/>e.g., v17.2.0]
        Y --> Z[Build release packages<br/>Omnibus, Docker, etc.]
        Z --> AA[Publish to packages.gitlab.com]
        AA --> AB[Available for Self-Managed<br/>installations]
        
        Y --> AC[Patch releases<br/>Twice monthly]
        AC --> AD[Tag patch version<br/>e.g., v17.2.1]
        AD --> Z
    end
    
    subgraph "Documentation Updates"
        E --> AE[Docs updated on main]
        AE --> AF[Deployed to docs.gitlab.com<br/>within 1 hour]
        X --> AG[Stable branch docs<br/>e.g., docs.gitlab.com/17.2/]
    end

    style U fill:#1f77b4
    style AB fill:#ff7f0e
    style AF fill:#2ca02c
    style H fill:#9467bd
```

## Post-Deployment Migrations

Post-deployment migrations have their own dedicated workflow and are not guaranteed to run within a specific timeframe. The deployment team reserves the right to run them when deemed necessary. However, they are always executed prior to release management tasks. For more details, see the [Post-Deploy Migration (PDM) Execution](https://handbook.gitlab.com/handbook/engineering/deployments-and-releases/deployments/#post-deploy-migration-pdm-execution) section in the deployments handbook.

## Related Documentation

For additional context on the deployment process, refer to the [Deploying Packages](https://handbook.gitlab.com/handbook/engineering/deployments-and-releases/deployments/#deploying-packages) section in the deployments and releases handbook.
