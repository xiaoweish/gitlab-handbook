---
title: "Secret detection Validity Checks Troubleshooting"
---

### When to use this runbook?

Use this runbook for troubleshooting Production issues related to Validity Checks feature.

## Monitoring

[Validity Checks monitoring](./validity-checks-monitoring.md) is the preferred dashboard for
identifying reliability issues. [Sidekiq dashboard](https://dashboards.gitlab.net/d/sidekiq-workers)
can supplement.

## Partner API high error rate

**Symptom**: Error rate > 10% on [dashboard](https://dashboards.gitlab.net/d/secret-detection-sd-partner-token-verify/93b6ec2)
(alert: `SecretDetectionPartnerAPIHighErrorRate`)

**Investigation**:

1. Identify affected partner(s) in dashboard breakdown
2. Check error type:
   - `network_error`: Connectivity issues
   - `rate_limit`: Rate limit exceeded
   - `response_error`: Invalid/unparseable response
3. Review partner status pages:
   - [AWS](https://status.aws.amazon.com)
   - [GCP](https://status.cloud.google.com)
   - [Postman](https://status.postman.com)
4. Check recent deployments: `git log --oneline -10 ee/lib/security/secret_detection/partner_tokens/`
5. Review logs: `service_class:PartnerTokenVerificationWorker AND error`

**Resolution**:

- If partner has known incident (< 1 hour): Wait for recovery
- If network error (multiple partners): Coordinate with SRE in #production
- If response error: Likely API contract change—file issue in #g_ast-secret-detection
- If persistent (> 6 hours): Disable partner (see [Disabling partners](#disabling-partners))

## Partner API high latency

**Symptom**: P95 latency > 5s on [dashboard](https://dashboards.gitlab.net/d/secret-detection-sd-partner-token-verify/93b6ec2)
(alert: `SecretDetectionPartnerAPIHighLatency`)

**Investigation**:

1. Check if systemic (all partners) or partner-specific
2. Review partner status pages for degraded performance
3. Test partner API from teleport Rails console:

```ruby
uri = URI('https://sts.amazonaws.com/')
start = Time.now
Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
  http.request(Net::HTTP::Get.new(uri.path))
end
puts "Latency: #{Time.now - start}s"
```

**Resolution**:

- P95 < 10s and improving: Monitor—will resolve
- P95 > 10s sustained (> 24h): Increase timeout in
`ee/lib/security/secret_detection/partner_tokens/base_client.rb`:

```ruby
DEFAULT_TIMEOUT = 10.seconds  # Was 5.seconds
```

- If still high after 24h: Disable partner (see [Disabling partners](#disabling-partners))

## Rate limits hit frequently

**Symptom**: > 0.1 req/s sustained 5+ min on [dashboard](https://dashboards.gitlab.net/d/secret-detection-sd-partner-token-verify/93b6ec2)
(alert: `SecretDetectionPartnerAPIRateLimitHit`)

**Investigation**:

1. Identify partner(s) hitting limits
2. Check current limits in `ee/lib/gitlab/application_rate_limiter.rb`:

```ruby
partner_aws_api: { threshold: -> { 400 }, interval: 1.second }
partner_gcp_api: { threshold: -> { 500 }, interval: 1.second }
partner_postman_api: { threshold: -> { 4 }, interval: 1.second }
```

3. Check Sidekiq queue depth via teleport:

```ruby
Sidekiq::Queue.new('security_secret_detection_partner_token_verification').size
```

4. Check for burst patterns: Large pipeline or multiple projects scanning

**Resolution**:

- Queue < 1k jobs: Normal, will clear within 1 hour
- Queue 1k–10k jobs: Monitor—rate limiter auto-throttles
- Queue > 50k jobs: Temporarily disable partner (see [Disabling partners](#disabling-partners))
- Persistent throttling (> 24h): Update rate limits or disable partner

## Network errors to partner APIs

**Symptom**: > 0.5 errors/sec on [dashboard](https://dashboards.gitlab.net/d/secret-detection-sd-partner-token-verify/93b6ec2)
(alert: `SecretDetectionPartnerAPINetworkErrors`)

**Investigation**:

1. Check which partner(s) affected
2. Verify connectivity from Rails console via teleport:

```ruby
# Test AWS
uri = URI('https://sts.amazonaws.com/')
begin
  Net::HTTP.get_response(uri)
  puts "✓ AWS reachable"
rescue => e
  puts "✗ AWS unreachable: #{e.message}"
end

# Test GCP
uri = URI('https://www.googleapis.com/oauth2/v1/tokeninfo')
begin
  Net::HTTP.get_response(uri)
  puts "✓ GCP reachable"
rescue => e
  puts "✗ GCP unreachable: #{e.message}"
end
```

3. Check DNS: `dig sts.amazonaws.com`
4. Check for firewall changes in #infrastructure
5. Check logs for SSL errors: `json.class:PartnerTokenVerificationWorker AND "SSL"`

**Resolution**:

- Single partner affected: Likely partner-side—disable partner, monitor status page
- Multiple partners affected: Likely GitLab network issue—coordinate with SRE
- SSL/TLS errors: Check certificate validity, may need CA bundle update

## Disabling partners

### Emergency disable (GitLab.com)

Edit `ee/lib/security/secret_detection/partner_tokens/registry.rb`:

```ruby
'AWS' => {
  client_class: ::Security::SecretDetection::PartnerTokens::AwsClient,
  rate_limit_key: :partner_aws_api,
  enabled: false  # ← Set to false
}
```

### Re-enable after incident

1. Verify issue resolved: Partner status "operational", network OK, error rate down
2. Code change
3. Monitor [dashboard](https://dashboards.gitlab.net/d/secret-detection-sd-partner-token-verify/93b6ec2)
for 10 minutes: Error rate < 2%, queue depth < 1k, P95 < 5s

## Manual token verification

To verify a token without waiting for background job:

Via Rails console (teleport):

```ruby
finding = Vulnerabilities::Finding.find(FINDING_ID)
token_type = finding.identifiers.find { |i|
  i['external_type'] == 'gitleaks_rule_id'
}&.dig('external_id')

partner_config = Security::SecretDetection::PartnerTokens::Registry.partner_for(token_type)
client = partner_config[:client_class].new
result = client.verify_token(finding.metadata['raw_source_code_extract'])

puts "Valid: #{result.valid}"
puts "Metadata: #{result.metadata}"
```

## Escalation

**Team**: Secret Detection (@gitlab-org/secure/secret-detection)

**Slack**: #g_ast-secret-detection

**On-call**: Check #production for SRE availability

**Quick checklist**:

- [ ] Issue confirmed on [dashboard](https://dashboards.gitlab.net/d/secret-detection-sd-partner-token-verify/93b6ec2)
- [ ] Checked partner status pages
- [ ] Reviewed recent code deployments
- [ ] Checked logs for errors
- [ ] Tried disabling partner (if emergency)
