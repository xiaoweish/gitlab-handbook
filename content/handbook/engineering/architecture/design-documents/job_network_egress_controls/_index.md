---
title: "Network Egress Controls for CI Job"
status: proposed
creation-date: "2025-10-29"
authors: [ "@vtak" ]
coach: [ "@josephburnett" ]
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

This design document outlines a path towards implementing network egress controls allowing users to configure
network access for runner workloads at various levels (e.g instance, group, project, runner, etc.).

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
There are also many domains which share the same IP range through services like Cloudflare.

Thus, we need to allow users to configure the network egress through hostnames, IPs, CIDR.

## Solution

To overcome the challenges mentioned above, we must use DNS interception to dynamically learn hostname and IP mapping.
At layer 4, filter on the IPs. At layer 7, filter on the hostname for HTTP(S) traffic.

This filtering can be done at different locations in the infrastructure.

1. **In-host filtering**
    1. The filtering occurs on the same host where the job is scheduled.
    1. There is an inherent risk of users being able to bypass this control if there is any privilege escalation in the CI job.
    1. The stronger the security boundary of the executor running the job, the lower the risk.
        For example, running a job in a microVM would make it more secure than running it in a container.
1. **Non-host filtering**
    1. The filtering occurs outside the host where the job is scheduled.
    1. This would involve running a Network Address Translation(NAT) instance which will filter the traffic
        and all jobs egress traffic goes through it.
    1. Identifying which network packet originated from which job and thus whether it should be allowed or
        not as per the job rules is a challenge since the NAT instance is common for all jobs.

In the interest of security, we will pursue **non-host filtering**.

### Network Address Translation(NAT) instance IP filtering

This is a non-host filtering approach where all the traffic originating from the job
is routed through Network Address Translation(NAT) instance behind a TCP load balancer.
These instances will filter traffic based on the job rules.

There are three problems to solve here -

1. How will we ensure the jobs cannot access the internet directly?
1. How will the NAT instance identify which network packet belongs to which job?
1. How will the NAT instance know which egress rules to apply for a given job?

**Use public/private subnets in the cloud for network accessibility**

1. Hosts running the jobs will be part of a private subnet.
1. NAT instances will be part of a public subnet.
1. All traffic from the private subnet will be routed to the public subnet through route tables.

We need to elaborate more on how this will work when the jobs are not running in the cloud but locally.

**Identifying the job for a network packet arriving in NAT instance**

1. For environments where only 1 job is scheduled on a host, the NAT instance can use the source IP
    of the network packet to identify the job associated with it and use the relevant egress rules for filtering.
1. However, there can be environments which have multiple jobs schedules on a host.
    1. The source IP of the network packet is not enough to identify the job associated with it.
    1. To overcome this, we must encapsulate all the network packets from a job with job metadata(e.g. job id).
    1. The NAT instance extracts the job metadata from the network packet and use the relevant egress rules for filtering.
    1. There are various packet encapsulation and decapsulation protocols.
        Notable amongst them are [GENEVE](https://datatracker.ietf.org/doc/html/rfc8926)
        and [VXLAN](https://datatracker.ietf.org/doc/html/rfc7348).
    1. However, this is out of scope for the first iteration.

**Passing job egress rules to NAT instance**

1. When a network packet arrives at the NAT instance, it will fetch the job rules from its local cache
    by using the source IP as the cache key.
1. If no information is found in the local cache, it will make a call to GitLab Runner to fetch the egress rules for the job.
1. The TTL of the cache keys will be based on the information received from GitLab Runner about the job's timeout details.
1. Pulling the egress rules instead of pushing this information makes this component horizontally scalable and stateless.

We need to elaborate more on how this will authenticate with GitLab Runner.

#### Architecture

```plantuml
@startuml
!theme plain
skinparam backgroundColor #FEFEFE

title "Network Egress Controls: High-Level Architecture"

' Define cloud regions
rectangle "Private Subnet(s)" #E8F5E9 {
    rectangle "Runner Host Pool" {
        component "Runner Host 1\n10.1.1.1" as host1 {
            agent "Job A" as jobA
        }
        component "Runner Host 2\n10.1.2.1" as host2 {
            agent "Job B" as jobB
        }
    }
}

rectangle "Public Subnet" #E3F2FD {
    rectangle "NAT Instance Pool (1/subnet)" {
        component "NAT Instance 1\n(10.0.1.1)" as nat1 {
            database "Local Cache" as cache1
        }
        component "NAT Instance 2\n(10.0.2.1)" as nat2 {
            database "Local Cache" as cache2
        }
    }
}

component "Runner Manager" as runner #FFF3E0

cloud "Internet" as internet #F5F5F5

' Connections
runner -[hidden]down- host1
host1 -down-> nat1 : All traffic\n(via route table)
host2 -down-> nat2 : All traffic\n(via route table)

nat1 -down-> internet : Filtered traffic
nat2 -down-> internet : Filtered traffic

runner -right-> host1 : Start job
runner -right-> host2 : Start job

nat1 .left.> runner : Fetch rules by IP\n(on cache miss)
nat2 .left.> runner : Fetch rules by IP\n(on cache miss)

note top of "Private Subnet(s)"
  Route table configuration:
  - Each host subnet routes to specific NAT
  - Distribution via routing rules
  - Example: 10.1.1.0/24 → NAT-1
           10.1.1.0/24 → NAT-2
end note

note bottom of "NAT Instance Pool (1/subnet)"
  Benefits:
  - All protocols/ports supported
  - Upgrades can be performed on each subnet individually
  - NAT instance failure only affects subset
end note

@enduml
```

```plantuml
@startuml
!theme plain
skinparam backgroundColor #FEFEFE

title "NAT Instance: Internal Traffic Processing"

rectangle "NAT Instance (Linux)" #E8F4FD {
    rectangle "Kernel Space" #FFE8E8 {
        component "netfilter/iptables" as netfilter {
            queue "PREROUTING" as pre
            queue "FORWARD" as forward
            queue "POSTROUTING" as post
        }
        component "conntrack" as ct
    }
    
    rectangle "User Space" #E8F5E9 {
        component "Rule Engine\n(Custom Service)" as rule_engine
        component "DNS Interceptor\n(CoreDNS/dnsmasq)" as dns
        component "L7 Inspector\n(Optional - for HTTP/S)" as l7
        database "Local Cache\n(IP→Rules)" as cache
    }
    
    component "Runner API Client" as api
}

' Flow
pre --> ct : Track\nconnections
ct --> forward : Apply\nfiltering
forward --> rule_engine : Check rules\n(via NFQUEUE)
rule_engine --> cache : Lookup
cache ..> api : Fetch on\nmiss
forward --> post : Allowed
post --> post : SNAT

note bottom
  Handles ALL protocols:
  - TCP (all ports)
  - UDP (all ports)  
  - ICMP
  - Any other IP protocol
end note

@enduml
```

```plantuml
@startuml
!theme plain
skinparam backgroundColor #FEFEFE
skinparam sequenceMessageAlign center

title "Job Lifecycle: Single Job per Host with NAT Instance"

participant "GitLab" as gitlab
participant "Runner Manager" as runner
participant "Runner Host\n(10.1.2.3)" as host
participant "NAT Instance\n(10.0.1.1)" as nat
participant "Internet" as internet

== Job Setup Phase ==

gitlab -> runner : Submit job with\negress rules

note over gitlab
  job_id: 1001
  network_isolation:
    mode: "allow_list"
    allowed:
      - gitlab.com
      - pypi.org
    cidrs:
      - 10.0.0.0/8
end note

runner -> runner : Store job metadata:\n- job_id: 1001\n- host_ip: 10.1.2.3\n- egress_rules: {...}\n- timeout: 3600s

runner -> host : Start job 1001

host -> host : Execute job process

== DNS Resolution Phase ==

host -> nat : DNS query for pypi.org\n(UDP port 53)

nat -> nat : Intercept DNS request\nLearn: pypi.org → 151.101.0.223

nat -> internet : Forward DNS query

internet -> nat : DNS response:\npypi.org = 151.101.0.223

nat -> nat : Cache DNS mapping:\npypi.org → 151.101.0.223

nat -> host : DNS response

== First Data Packet ==

host -> nat : TCP SYN packet\nSrc: 10.1.2.3:45678\nDst: 151.101.0.223:443

nat -> nat : 1. Check local rule cache\n   for 10.1.2.3

note over nat
  Cache miss!
end note

nat -> runner : GET /api/v1/jobs/by-ip/10.1.2.3

runner -> nat : Return job metadata:\n{job_id: 1001,\n allowed: [gitlab.com, pypi.org],\n cidrs: [10.0.0.0/8],\n timeout: 3600}

nat -> nat : Store in local cache:\n- Key: 10.1.2.3\n- Value: rules\n- TTL: 3600s

nat -> nat : Check if allowed:\n1. Is 151.101.0.223 in allowed CIDRs? No\n2. Is 151.101.0.223 in DNS cache for\n   allowed domain? Yes (pypi.org) ✓

nat -> internet : Forward packet with SNAT\nSrc: 10.0.1.1:12345\nDst: 151.101.0.223:443

internet -> nat : Response packet\nSrc: 151.101.0.223:443\nDst: 10.0.1.1:12345

nat -> host : Forward response\nSrc: 151.101.0.223:443\nDst: 10.1.2.3:45678

note over nat
  Connection tracked by conntrack
  Future packets in this flow
  are automatically allowed
end note

== Subsequent Packets (Same Connection) ==

host -> nat : More packets in same TCP flow

nat -> nat : conntrack match:\nEstablished connection ✓\n(no rule lookup needed)

nat -> internet : Forward with SNAT

== New Connection to Blocked Site ==

host -> nat : DNS query for malicious.com

nat -> nat : Intercept DNS\nCheck against allowed domains\nmalicious.com not allowed ✗

nat -> host : DNS NXDOMAIN response\n(fake "not found")

note over host
  Application sees DNS failure
  No TCP connection attempted
end note

== Direct IP Connection (Blocked) ==

host -> nat : TCP SYN to 1.2.3.4:80\n(no DNS lookup)

nat -> nat : 1. Cache hit for 10.1.2.3\n2. Check: Is 1.2.3.4 allowed?\n   - Not in CIDRs ✗\n   - Not in DNS cache ✗

nat -x host : DROP packet (no response)

note over host
  TCP connection times out
end note

== Cache Expiration ==

note over nat
  After TTL expires (3600s):
  - Rules for 10.1.2.3 evicted
  - DNS cache may persist longer
  - Next NEW connection triggers fetch
end note

== Job Cleanup ==

host -> runner : Job 1001 completed

runner -> runner : Mark job completed\nCleanup after timeout + grace

@enduml
```

#### Architecture for multiple jobs on the same host

This is out of scope for the first iteration. The primary reason for this are

- Increase in scope and complexity.
- The GENEVE Agent can be hijacked through some privilege escalation of the job on the host.

For this diagram, we have chosen GENEVE over VXLAN since VXLAN uses a fixed-size header while
GENEVE has an extensible header format that can accomodate metadata for more advanced features.
However, more research is needed to identify whether we should use GENEVE or VXLAN or some other
networking virtualization protocol.

There are cloud provided tools which can perform automatic network packet encapsulation/decapsulation
without needing an agent on the host running the job. e.g. AWS Gateway Load Balancer,
GCP Network Security Integration, Azure Gateway Load Balancer.
These can be further explored to tackle this issue.

```plantuml
@startuml
!theme plain
skinparam backgroundColor #FEFEFE

title "Architecture for Multiple Jobs per Host (with GENEVE)"

rectangle "Runner Host (10.1.2.3)" #FFE8E8 {
    rectangle "Jobs" {
        agent "Job X\n(ID: 1001)" as jobX
        agent "Job Y\n(ID: 1002)" as jobY
        agent "Job Z\n(ID: 1003)" as jobZ
    }
    
    component "GENEVE Agent" as geneve_agent {
        note right
          Encapsulates packets with:
          - GENEVE VNI = Job ID
          - Original packet preserved
        end note
    }
}

rectangle "NAT Instance" #E8F4FD {
    component "GENEVE Decoder" as decoder
    component "Job Identifier" as identifier
    database "Local Rule Cache\n(Job ID → Rules)" as cache
    component "Packet Filter" as filter
    component "NAT Processor" as nat
}

component "Runner Manager" as runner #FFF3E0

cloud "Internet" as internet

' Job traffic flow
jobX --> geneve_agent : Packet to gitlab.com
jobY --> geneve_agent : Packet to pypi.org
jobZ --> geneve_agent : Packet to npm.org

geneve_agent --> decoder : "[VNI=1002]\n[Src: 10.1.2.3]\n[Dst: pypi.org]"

' NAT processing
decoder --> identifier : Extract Job ID\nfrom VNI
identifier --> cache : Lookup rules\nfor Job 1002

cache ..> runner : Fetch rules by Job ID\n(on cache miss)
runner ..> cache : Return rules + TTL

identifier --> filter : Apply rules
filter --> nat : Allowed traffic
nat --> internet : SNAT + Forward

note bottom of cache
  Local cache entries:
  Job 1001 → allow: [gitlab.com], TTL: 3600s
  Job 1002 → allow: [pypi.org], TTL: 1800s
  Job 1003 → block: all, TTL: 900s
  
  Cache eviction based on TTL
  (derived from job timeout)
end note

@enduml
```

#### Pros

1. Network filtering is not on the same host where the job is running; providing a better security posture.

#### Cons

1. Requires additional components to be deployed along with the Runner.

#### Prior art and other helpful links

1. [Integrate your custom logic or appliance with AWS Gateway Load Balancer](https://aws.amazon.com/blogs/networking-and-content-delivery/integrate-your-custom-logic-or-appliance-with-aws-gateway-load-balancer/)
1. [AWS Gateway Load Balancer Tunnel Handler example](https://github.com/aws-samples/aws-gateway-load-balancer-tunnel-handler)
1. [All Tunnels Lead to GENEVE](https://blogs.cisco.com/datacenter/all-tunnels-lead-to-geneve)
1. [Palo Alto Networks Software Firewalls in Google Cloud with Network Security Integration (NSI)](https://github.com/PaloAltoNetworks/google-cloud-nsi-tutorial)
1. [Using Geneve Tunnels to Implement Istio Ambient Mesh Traffic Interception](https://tetrate.io/blog/using-geneve-tunnels-to-implement-istio-ambient-mesh-traffic-interception)
1. [Transparent Traffic Intercepting and Routing in the L4 Network of Istio Ambient Mesh](https://tetrate.io/blog/transparent-traffic-intercepting-and-routing-in-the-l4-network-of-istio-ambient-mesh)

## Alternate solutions considered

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
1. When multiple jobs run on the same host, identifying which network packet originated from which job and whether it
    should be allowed or not as per the job rules is a challenge since the eBPF program is common for all jobs.
    While Cgroups/network namespaces can be explored to overcome this on Unix systems,
    similar equivalents are not available on other OS like Windows.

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

**Demo of basic eBPF IP filtering**

https://youtu.be/f8e1CdYiFb4 is a demo on how eBPF can be used to filter network packets for a given IP or CIDR.

**Prior art and other helpful links**

1. [Cilium](https://github.com/cilium/cilium)
1. [Locking Down External Access with DNS-Based Policies](https://docs.cilium.io/en/stable/security/dns/)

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

### HTTP(s) request filter for processes

**Prior art and other helpful link**

1. [httpjail](https://github.com/coder/httpjail)

**Cons**

1. Non HTTP protocols like SSH, FTP are not handled which can limit this capability

### Custom DNS resolvers

**Cons**

1. Custom DNS resolvers can be easily bypassed by a bad actor

### Non-transparent HTTP/HTTPS proxies

**Cons**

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

1. [GitLab Issue #557204](https://gitlab.com/gitlab-org/gitlab/-/issues/557204)
1. [eBPF filtering with DNS interception design proposal](https://gitlab.com/gitlab-org/gitlab/-/issues/557204#note_2799156054)
1. [Network namespace based egress filtering through iptables/nftables](https://gitlab.com/gitlab-org/gitlab/-/issues/557204#note_2850177462)
