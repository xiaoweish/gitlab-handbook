---
title: Consolidated Dedicated Migration Process
---

## Keeping Lint Happy

### Consolidated Migration Process

#### KickOff (1 business day)

Initial project kickoff and setup activities.

#### Technical Discovery & Platform Setup (35 business days)

##### Technical Discovery (DRI: Technical Architect, Migration Engineer)

<i class="far fa-folder-open"></i>[Tech Discovery Templates](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/tree/main/.gitlab/issue_templates/tech_discovery)

- [ ] [Receive Primary Secondary Region Info](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/receive_primary_secondary_region_info_template.md)
- [ ] [Receive Primary Secondary Private Link Availability Info](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/receive_primary_secondary_pvt_lnk_availability_info_template.md)
- [ ] [Receive BYOD Info](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/receive_byod_info_template.md)
- [ ] [Receive Gitaly Storage Configuration](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/receive_gitaly_storage_configuration_template.md)
- [ ] [Receive SMTP Settings](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/receive_smtp_settings_template.md)
- [ ] [Send Switchboard Invite - Tech Discovery](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/send_switchboard_invite_template.md)
- [ ] [Receive Secrets and SSH Keys](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/tech_discovery/receive_secrets_and_ssh_keys_template.md)
- [ ] [Receive Full Networking Diagram](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Share Pre/Post Wave Migration Template](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Share Unavailable Features Impact Matrix](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Coordinate Upgrade Plan](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Receive Evaluate Data](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Develop Remediation Plan for Outlier Projects](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Remediation Plan Acceptance and Sign-off](https://gitlab.com) <!-- CREATED URL -->

#### Source Instance Preparation (N days)

##### Source Instance Setup (DRI: Technical Architect, Migration Engineer)

<i class="far fa-folder-open"></i>[Source Instance Preparation Templates](https://gitlab.com) <!-- CREATED URL -->

- [ ] [Provision Administrator Token - Source](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Adjust API Rate Limits - Source](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Finalize Upgrade Plan](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Start Upgrade Cycle](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Set Up Monitoring on SM Instance](https://gitlab.com) <!-- CREATED URL -->

#### Source Data Preparation (N days)

##### Data Remediation & Sanitization (DRI: Technical Architect, Migration Engineer)

<i class="far fa-folder-open"></i>[Source Data Preparation Templates](https://gitlab.com) <!-- CREATED URL -->

- [ ] [Execute Remediation Plan](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Trim Outlier Projects](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Update User Emails](https://gitlab.com) <!-- CREATED URL -->

#### Dedicated Instance Provisioning (45 business days)

##### Dedicated Instance Setup (DRI: EA Engineer, Migration Engineer, Technical Architect)

<i class="far fa-folder-open"></i>[Dedicated Instance Provisioning Templates](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/tree/main/.gitlab/issue_templates/dedicated_instance_provisioning)

- [ ] [Receive BYOK](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/receive_byok_template.md) (DRI: Technical Architect)
- [ ] [Provision PreProd Instance](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/provision_preprod_instance_template.md) (DRI: EA Engineer)
- [ ] [Provision Prod Instance](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/provision_prod_instance_template.md) (DRI: EA Engineer)
- [ ] [Configure Gitaly Storage Mappings](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/configure_gitaly_storage_mappings_template.md) (DRI: EA Engineer)
- [ ] [Configure Dedicated Instance API Rate Limits](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Provision Administrator Token - Dedicated](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Finalize Networking Review](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Finalize Networking Configuration](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Provision Migration VM](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Provision Grafana OpenSearch Access for Migration Team](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/provision_grafana_opensearch_access_for_migration_team_template.md) (DRI: EA Engineer)
- [ ] [Setup Inbound Private Link for PreProd](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/setup_inbound_private_link_for_preprod_template.md) (DRI: EA Engineer)
- [ ] [Setup Inbound Private Link for Prod](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/setup_inbound_private_link_for_prod_template.md) (DRI: EA Engineer)
- [ ] [Setup Outbound Private Link for PreProd](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/setup_outbound_private_link_for_preprod_template.md) (DRI: EA Engineer)
- [ ] [Setup Outbound Private Link for Prod](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/dedicated_instance_provisioning/setup_outbound_private_link_for_prod_template.md) (DRI: EA Engineer)
- [ ] [Send Switchboard Invite - Dedicated Instance](https://gitlab.com) <!-- CREATED URL -->
- [ ] [Configure SAML/SCIM/SSO](https://gitlab.com) <!-- CREATED URL -->

#### PreProd Connectivity Verification (N days)

##### PreProd Testing & Validation (DRI: EA Engineer)

<i class="far fa-folder-open"></i>[PreProd Connectivity Verification Templates](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/tree/main/.gitlab/issue_templates/preprod_connectivity_verification) <!-- CREATED URL -->

- [ ] [PreProd Testing](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/preprod_connectivity_verification/preprod_testing_template.md) <!-- CREATED URL -->

#### Pilot Migration (N days)

##### Pilot Migration Execution (DRI: Migration Engineer)

<i class="far fa-folder-open"></i>[Pilot Migration Templates](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/tree/main/.gitlab/issue_templates/pilot_migrations)

- [ ] [Provision API Tokens](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/provision_api_tokens_template.md)
- [ ] [Configure SAML/SCIM and Provision Users](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/configure_saml_scim_and_provision_users_template.md)
- [ ] [Validate User Provisioning](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/validate_user_provisioning_template.md)
- [ ] [Generate Listing Data from Source - Pilot](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/generate_listing_data_from_source_template.md)
- [ ] [Select Pilot Migration Projects](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/select_pilot_migration_projects_template.md)
- [ ] [Execute Pilot Migration Wave](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/execute_pilot_migration_wave_template.md)
- [ ] [Validate User Mapping](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/validate_user_mapping_template.md)
- [ ] [Validate and Update Post-Wave Developer Experience](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/validate_and_update_post_wave_developer_experience_template.md)
- [ ] [Validate and Update Networking Template](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/validate_and_update_networking_template.md)
- [ ] [Validate and Update Instance Performance Template](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/pilot_migrations/validate_and_update_instance_performance_template.md)

#### Wave Planning (N days)

##### Migration Wave Planning (DRI: Migration Engineer)

<i class="far fa-folder-open"></i>[Wave Planning Templates](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/tree/main/.gitlab/issue_templates/migration_waves)

- [ ] [Generate Listing Data from Source - Production](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/generate_listing_data_from_source_template.md)
- [ ] [Receive Wave List from Customer](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/receive_wave_list_from_customer_template.md)
- [ ] [Plan Waves and Wave Cadence](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/plan_waves_and_wave_cadence_template.md)
- [ ] [Finalize Pre/Post Developer Experience Plan](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/finalize_pre_post_developer_experience_plan_template.md)
- [ ] [Finalize Wave Communications Template](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/finalize_wave_communications_template.md)

#### Migration Execution (N days)

##### Execute Production Migration Waves (DRI: Migration Engineer)

<i class="far fa-folder-open"></i>[Migration Execution Templates](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/tree/main/.gitlab/issue_templates/migration_waves)

- [ ] [(T-Minus 1 Week) Lock Migration Wave](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/lock_wave_template.md)
- [ ] [Send Pre-Wave Communications](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/send_pre_wave_communications_template.md)
- [ ] [Start Wave Thread](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/start_wave_thread_template.md)
- [ ] [Execute Wave](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/execute_wave_template.md)
- [ ] [Send Post-Wave Communication](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/send_post_wave_communication_template.md)
- [ ] [Execute and Update Post-Wave Developer Experience](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/dedicated-migrations-group/test-automations-project/-/blob/main/.gitlab/issue_templates/migration_waves/execute_and_update_post_wave_developer_experience_template.md)