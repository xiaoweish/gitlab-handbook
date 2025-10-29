---
title: "Network Egress Controls for CI Job"
status: proposed
creation-date: "2025-10-29"
authors: [ "@vtak" ]
coach: [ ]
approvers: [  ]
owning-stage: "~devops::verify"
participating-stages: [ ]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

Currently, a CI job runs with unrestricted network egress access.
This creates security risks which can be exploited by bad actors.
Any malicious code (e.g. bad library version bump) can result in code exfiltration as part of CI job execution.

While users can control the network in their infrastructure for self-hosted runners,
it requires a custom setup which is cumbersome.

This design document outlines the possible paths toward implementing these network egress controls and the challenges.
This will allow users to configure control over network access for runner workloads at various levels
(e.g instance, group, project, runner, etc.).

## Motivation

Adding a new package or updating the version of an existing one in a project is a common task performed by users.
Yet, such a mundane thing can result in a security attack (e.g. code exfiltration) if the package is malicious.

This problem becomes worse when considering AI agents that run in CI jobs where users cannot approve each command when
agents run autonomously, while users also cannot control what an agent executes, as they can for a CI job, due to the
non deterministic nature of agents. These AI agents can be manipulated through prompt injection attacks to exfiltrate data
or perform malicious network requests.

Thus, there is a need to provide a layer of defense through network restrictions for each CI job.
Users should have configurable control over network access for runner workloads at various levels
(e.g instance, group, project, runner, etc.)
Users should be able to choose from multiple network security modes: full network access (current default) vs allow list specified domains/IPs.

## Problem

A network request can either be L4 or L7 layer in the OSI model.
The hostname of the request is only available in the L7 layer.
To effectively filter network traffic, we cannot rely on hostname filtering alone.
We need to filter the network traffic on the IPs to capture L4 traffic.
However, expecting users to provide IPs in the allow list is not feasible.
Some services do not have a static IP range.
To overcome this, we must use DNS interception to dynamically learn hostname to IP mapping and then filter on the IPs.

This filtering can be done at different locations in the infrastructure. These can be classified as -

1. **In-host filtering**
    1. The filtering occurs on the same host where the job is scheduled.
    1. There is an inherent risk of users being able to bypass this control if there is any privilege escalation in the CI job.
    1. The stronger the security boundary of the executor running the job, the lower the risk.
      For example, running a job in a microVM would make it more secure than running it in a container.
1. **Non-host filtering**
    1. The filtering occurs outside the host where the job is scheduled.
    1. This would involve running a Network Address Translation(NAT) instance which will filter the traffic
      and all jobs egress traffic goes through it.
    1. Identifying which network packet originated from which job and thus whether it should be allowed or not as per the job rules
      is a challenge since the NAT instance is common for all jobs.

## Possible solutions

### eBPF filtering with DNS interception

On the host where the job is scheduled,

1. Add an eBPF program which filters network packet based on IPs in an allow list.
1. Add DNS interception which learns about hostname to IP mapping and updates the allow list.
1. How to handle different domains with shared IP addresses would also require keeping a track of IP to hostname mapping while filtering.

**Pros**

1. Transparent to the user applications.

**Cons**

1. Complex.
1. Possibility of conflict with other security tools which use eBPF.
1. In case of a privilege escalation from within the job, the eBPF program can be removed by a malicious program.
1. When multiple jobs run on the same host, identifying which network packet originated from which job and thus whether it
    should be allowed or not as per the job rules is a challenge since the eBPF program is common for all jobs.
    Cgroups/network namespaces can be explored to overcome this.

```plantuml
@startuml
!define RECTANGLE class
skinparam componentStyle rectangle
skinparam rectangle {
  BackgroundColor<<namespace>> LightBlue
  BackgroundColor<<host>> LightGray
  BackgroundColor<<network>> LightGreen
  BackgroundColor<<proxy>> LightYellow
  BackgroundColor<<kernel>> Red
  BackgroundColor<<ebpf>> Orange
}

rectangle "Host System" <<host>> {
  rectangle "Container/VM for CI Job 1" <<namespace>> {
    rectangle "CI Job 1\nProcess" as job1
    rectangle "Sidecar 1\nService" as sidecar1
    rectangle "Sidecar 2\nService" as sidecar2
    
    component "Network Interface\n(eth0 in container)" as container_eth <<network>>
    
    job1 -down-> container_eth : uses
    sidecar1 -down-> container_eth : uses
    sidecar2 -down-> container_eth : uses
  }
  
  rectangle "Kernel Space" <<kernel>> {
    component "eBPF Program\n(TC/XDP Hook)" as ebpf_prog <<ebpf>> {
      note right : Filters based on IP\nChecks eBPF maps\nAllow/Drop decision
    }
    
    database "eBPF Maps" as ebpf_maps <<ebpf>> {
      note bottom
        allowed_ips_map:
          104.16.1.35 → api.openai.com
          140.82.112.4 → github.com
        allowed_cidrs_map:
          10.0.0.0/8 → allowed
    end note
    }
  }
  
  rectangle "DNS Proxy\n(Userspace)" as dns_proxy <<proxy>> {
    note left
      **Functions:**
      • Intercept DNS via iptables/eBPF
      • Check domain allowlist
      • Update eBPF maps on resolution
      • Return NXDOMAIN for blocked
      • Watch /etc/hosts changes
    end note
  }
  
  component "iptables/eBPF redirect" as redirect <<ebpf>>
  
  component "Physical NIC\n(eth0/ens0)" as eth0 <<network>>
  
  ' Connections
  container_eth --> redirect : DNS traffic
  redirect --> dns_proxy : UDP:53 redirect
  
  container_eth --> ebpf_prog : All traffic
  ebpf_prog --> ebpf_maps : Lookup IP
  dns_proxy --> ebpf_maps : Update allowed IPs
  
  ebpf_prog --> eth0 : Allowed traffic
  dns_proxy --> eth0 : DNS queries\nto 8.8.8.8
}

@enduml
```

**Demo of basic eBPF IP filtering** - https://youtu.be/f8e1CdYiFb4

### Network namespace based egress filtering through iptables/nftables

1. Start the job within a new network namespace.
1. Use iptables/nftables rules to forward all egress traffic from the above network namespace to a proxy running on the host.
1. For a given network namespace, the proxy will intercept all DNS requests and remember hostname to IP mappings and only allow specific traffic as per the rules.

**Pros**

1. Transparent to the user applications.
1. iptables/nftables are battle tested tools.
1. Conflict with other tools on the host is reduced since we use a network namespace.
1. Easier maintainable as compared to other solutions.

**Cons**

1. In case of a privilege escalation from within the job, the iptables/nftables rules can be removed/changed by a malicious program.

```plantuml
@startuml
!define RECTANGLE class
skinparam componentStyle rectangle
skinparam rectangle {
  BackgroundColor<<namespace>> LightBlue
  BackgroundColor<<host>> LightGray
  BackgroundColor<<network>> LightGreen
  BackgroundColor<<proxy>> LightYellow
  BackgroundColor<<filter>> Orange
}

rectangle "Host System" <<host>> {
  rectangle "Network Namespace for CI Job 1" <<namespace>> {
    rectangle "CI Job 1\nProcess" as job1
    rectangle "Sidecar 1\nService" as sidecar1
    rectangle "Sidecar 2\nService" as sidecar2
    
    component "veth1 (10.200.X.2)" as veth1_inner <<network>>
    
    job1 -down-> veth1_inner : uses
    sidecar1 -down-> veth1_inner : uses
    sidecar2 -down-> veth1_inner : uses
  }
  
  component "veth0 (10.200.X.1)" as veth0 <<network>>
  
  rectangle "iptables/nftables" <<filter>> as iptables {
    note right : REDIRECT TCP → Transparent Proxy\nREDIRECT UDP:53 → DNS Proxy
  }
  
  rectangle "DNS Proxy\n(CoreDNS/custom)" as dns_proxy <<proxy>>
  rectangle "Transparent\nHTTP/HTTPS/TCP Proxy\n(mitmproxy/custom)" as http_tcp_proxy <<proxy>>
  
  component "Physical NIC\n(eth0/ens0)" as eth0 <<network>>
  
  ' Connections
  veth1_inner --|> veth0 : veth pair
  veth0 -down-> iptables : packets
  iptables -down-> dns_proxy : UDP:53
  iptables -down-> http_tcp_proxy : TCP:80/443
  dns_proxy -right-> http_tcp_proxy : Update IP Map
  dns_proxy -down-> eth0 : DNS queries
  http_tcp_proxy -down-> eth0 : HTTP/HTTPS/TCP
}

@enduml
```

### NAT instance IP filtering

1. Encapsulate all network packets with the job ID and forward them to the Network Address Translation(NAT) instance.
1. NAT extracts job ID from the packet and filters them based on the rules.
1. Information about the rules to apply for a given job ID can either be pushed to the NAT through
    Runner/GitLab or can be pulled by the NAT from Runner/GitLab.

**Pros**

1. Network filtering is not on the same host where the job is running; providing a better security posture.

**Cons**

1. Requires additional components to be deployed along with the Runner.
1. Encapsulating job ID in each network packet from the job can become challenging. Some way is needed to ensure that
    the encapsulation of the packets is not tampered with even in case of privilege escalation in the job.

```plantuml
@startuml
!theme plain
skinparam backgroundColor #FEFEFE

title NAT filtering of job traffic

rectangle "Host running the jobs" #FFE8E8 {
    agent "Job A" as jobA
    agent "Job B" as jobB  
    agent "Job C" as jobC
    
    note right
        How does NAT know
        which rules to apply
        to which packet?
    end note
}

rectangle "Adding metadata to egress packets: VXLAN Encapsulation" #E8F5E9 {
    note as solution
        **Each packet carries a Job ID:**
        
        Original: [SRC_IP | DST_IP | DATA]
                      ↓
        Wrapped:  [VXLAN Header (VNI=JobID) | Original Packet]
        
        VNI 1001 = Job A (allow gitlab.com)
        VNI 1002 = Job B (allow pypi.org)  
        VNI 1003 = Job C (block all)
    end note
}

rectangle "NAT Processing" #E8F4FD {
    queue "1. Extract VNI\nfrom packet" as step1
    queue "2. Lookup rules\nfor that Job ID" as step2
    queue "3. Apply filter\n(allow/block)" as step3
    queue "4. Forward or drop" as step4
    
    step1 --> step2
    step2 --> step3
    step3 --> step4
}

jobA --> solution : "Tag with\nVNI 1001"
jobB --> solution : "Tag with\nVNI 1002"
jobC --> solution : "Tag with\nVNI 1003"

solution --> step1

@enduml
```

## Non feasible solutions

1. HTTP(s) request filter for processes
    1. Non HTTP protocols like SSH, FTP are not handled which can limit this capability
1. Custom DNS resolvers
    1. Custom DNS resolvers can be easily bypassed by a bad actor
1. Non-transparent HTTP/HTTPS proxies
    1. Requires the user applications to respect the proxying environment variables which cannot be guaranteed.

## Factors to consider for each solution

1. How to handle bypassing of DNS
1. How to handle /etc/hosts in the job and/or host (e.g. localhost)
1. How to handle direct IPs in allow list
1. How to handle private IPs in allow list (e.g. 127.0.0.1)
1. How to handle wildcard domains in allow list
1. How to handle shared IP addresses for multiple domains
1. How to handle privilege escalation in the job which can result in bypassing these controls
1. How to effectively allow list the traffic needed for running the job (e.g. pulling the image, communication with runner, etc.)
1. Can the network controls be misused (e.g. denial-of-service(DoS) attacks by misusing them)

## References

- [GitLab Issue #557204](https://gitlab.com/gitlab-org/gitlab/-/issues/557204).
- [eBPF filtering with DNS interception design proposal](https://gitlab.com/gitlab-org/gitlab/-/issues/557204#note_2799156054).
- [Network namespace based egress filtering through iptables/nftables](https://gitlab.com/gitlab-org/gitlab/-/issues/557204#note_2850177462)
