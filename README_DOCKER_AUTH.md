# Docker Hub Authentication Setup for GitLab CI/CD

This document explains how to configure Docker Hub authentication for the GitLab CI/CD pipeline to resolve image pull authentication issues.

## Problem
The pipeline was failing with "unauthorized: authentication required" errors when pulling Docker images from Docker Hub for the `build` and `vale` jobs.

## Solution
Added Docker Hub authentication to the GitLab CI/CD pipeline configuration.

## Required GitLab CI/CD Variables

To complete the setup, you need to add the following masked variables in your GitLab project settings:

1. Navigate to **Project Settings > CI/CD > Variables**
2. Add the following variables as **masked** variables:

### DOCKER_HUB_USERNAME
- **Type**: Variable
- **Key**: `DOCKER_HUB_USERNAME`
- **Value**: Your Docker Hub username
- **Flags**: ✅ Masked, ❌ Protected (unless you only want it available on protected branches)

### DOCKER_HUB_PASSWORD
- **Type**: Variable  
- **Key**: `DOCKER_HUB_PASSWORD`
- **Value**: Your Docker Hub password or access token (recommended)
- **Flags**: ✅ Masked, ❌ Protected (unless you only want it available on protected branches)

## Security Recommendations

1. **Use Access Tokens**: Instead of your Docker Hub password, create a personal access token:
   - Go to Docker Hub > Account Settings > Security
   - Create a new access token with read permissions
   - Use this token as the `DOCKER_HUB_PASSWORD` value

2. **Mask Variables**: Always mark these variables as "Masked" to prevent them from appearing in job logs

3. **Limit Scope**: Consider marking variables as "Protected" if you only need Docker authentication on protected branches

## Changes Made

The following changes were made to `.gitlab-ci.yml`:

1. **Global before_script**: Added Docker login to the default configuration
2. **Build job**: Added specific Docker authentication before_script
3. **Vale job**: Added specific Docker authentication before_script

## Testing

After adding the required CI/CD variables:

1. Trigger a new pipeline run
2. Verify that both `build` and `vale` jobs can successfully pull their Docker images
3. Check that the jobs complete without authentication errors

## Alternative Solutions

If Docker Hub authentication is not feasible, consider these alternatives:

1. **Use GitLab Container Registry**: Mirror the required images to your project's container registry
2. **Use alternative registries**: Find equivalent images from registries that don't require authentication
3. **Change pull policy**: Modify the pull policy from "always" to "if-not-present" to reduce authentication frequency

## Images Affected

- `hugomods/hugo:exts-0.149.0` (build job)
- `jdkato/vale:v3.11.2` (vale job)