---
layout: handbook-page-toc
title: "ADR 005: Perform sha256 calculation in PublishProvenanceService"
description: "Architecture Decision Record for decision surrounding the appropriate location for the calculation of SHA-256 hash of artifact file which is required for provenance attestations."
---

## Context

The pipeline security group is working towards providing users with [SLSA Level 3 Provenance Attestations](/handbook/engineering/architecture/design-documents/slsa_level_3/).

As a high-level summary, [as stated in the design document](/handbook/engineering/architecture/design-documents/slsa_level_3/),
a provenance statement is a JSON document that correlates the SHA-256 of an
artifact with the build information. A worker then performs a [digital signature](/handbook/engineering/architecture/design-documents/slsa_level_3/decisions/004_attestation_in_sidekiq/),
which is called a provenance attestation. This SHA-256 is the sole mechanism through which the artifacts, also called the subjects, are identified. See the [subject documentation](https://github.com/in-toto/attestation/blob/7aefca35a0f74a6e0cb397a8c4a76558f54de571/spec/v1/statement.md) for more information.

At GitLab, job artifacts are stored within a zip file in object storage. Performing the SHA-256
calculation requires the retrieval of this zip file and reading of a file
within it, as demonstrated by the code example below:

```ruby
> file = Ci::Build.last.job_artifacts.filter { |a| a.file_type == "archive"
> }[0].file.file
> entry = Zip::File.open(file).entries[0]
> Digest::SHA256.hexdigest(entry.get_input_stream.read)
3c5bba498d6f7a2cb4c195cf0873c8b68c9407f04dfa9acaad7fe4875e5e93f1
```

This ADR documents a decision made during the refinement of the "[Calculate sha256 digest of artifact on PublishProvenanceService](https://gitlab.com/gitlab-org/gitlab/-/issues/559267)"
issue. Initially, the pipeline security team decided to perform the calculation
of the SHA-256 of the artifacts within the Workhorse endpoint that generates the
[artifact metadata file](https://docs.gitlab.com/ci/jobs/job_artifacts/#view-all-job-artifacts-in-a-project).
The reasoning for this was that by calculating the hash at this stage, we could
avoid downloading the file.

While discussing options for the appropriate location within Workhorse to make
the required changes, team members provided feedback that the mechanism we were
employing to retrieve the file for hashing also resulted in the retrieval from
object storage. Additionally, [this endpoint is facing substantial latency already](https://gitlab.com/gitlab-org/gitlab-runner/-/issues/37220),
and the metadata generation will be decoupled from it.

## Options Considered

### 1. Performing the SHA-256 calculation within Workhorse

**Pros:**

* Workhorse is specifically designed for computationally expensive tasks such as
  this one.
* Go is faster than Ruby for tasks that are computationally expensive.

**Cons:**

* As highlighted above, there are significants concerns with causing additional
  latency on this endpoint.
* Substantial changes to this endpoint are planned. Customers have asked for the
  ability for runners to upload artifacts in multipart uploads, and the change
  we are proposing would [not be compatible](https://gitlab.com/gitlab-org/gitlab/-/issues/559267#note_2684581152)
  with this.
* Any changes within this critical code path will need to be carefully reviewed
  to avoid introducing any performance bottlenecks or issues with artifact
  generation.
* The endpoint which handles the upload of artifacts does *not* deal with files,
  but rather streams the upload directly into object storage. This makes it
  [particularly difficult](https://gitlab.com/gitlab-org/gitlab/-/issues/559267#note_2684581152)
  to perform the SHA-256 calculation of files within the zip due to the
  intrincacies of the [zip file
  format](https://en.wikipedia.org/wiki/ZIP_(file_format)).

### 2. Perform the hashing within the runner

**Pros:**

* Trivially easy to perform hashing of the files, as we have access to them
  prior to compression.

**Cons:**

* From a security perspective, runners execute untrusted code. This means they
  are not a suitable location to perform security sensitive operations such as
  file hashing.
* Runners are not part of the [trusted control plane](https://slsa.dev/spec/v1.0/verifying-systems#control-plane). We would
  need to confirm that performing the SHA-256 calculation outside of the control
  plane would be acceptable for SLSA level 3.
* There are data integrity concerns during transmition to object storage, where
  data corruption could alter the file and this is something we would need to
  prevent.
* We would need to transmit these hashes alongside the zip file, which is not
  trivial as there are several intermediary steps between upload and metadata
  generation.

### 3. Performing the signing within the PublishProvenanceService service

This service is called by the `PublishProvenanceWorker` sidekiq worker. There is
a [proof of concept](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/201393) available
for this implementation.

**Pros:**

* Any latency introduced would not impact Workhorse artifact generation.
* The code required to implement this can be written in Ruby, where most
  pipeline security developers have expertise.
* The solution is relatively simple.
* Mechanisms for retrieving and reading artifacts [already exist](https://gitlab.com/gitlab-org/gitlab/-/blob/master/lib/gitlab/ci/artifact_file_reader.rb)
  within the GitLab Rails codebase, and can be used as an example.
* [Secure coding guidelines for dealing with zip files](https://docs.gitlab.com/development/secure_coding_guidelines/#working-with-archive-files)
  are easily implemented within GitLab Rails.

**Cons:**

* Requires a download of the artifact file.
* Requires temporary storage for the artifact file as well as the artifact
  itself.

## Decision

The pipeline security team decided to choose `PublishProvenanceService` as the
location where to calculate the SHA-256 of artifacts. This was done mainly
because of the limitations that prevented us from implementing this within
Workhorse as described above.

## Consequences

### Positive

* We are not required to create several relatively complicated merge requests to
  change `gitlab-runner` and Workhorse.
* Implementation time is likely to be significantly reduced, provided we are
  able to easily mitigate any concerns around bandwidth and temporary storage
  space.

### Negative

* We will need to retrieve the artifact file and save it in temporary
  storage in order to read it. The impacts of this are mitigated by limiting the
  maximum file size, as well as pre-allocating the file to ensure sufficient
  [storage is available](https://gitlab.com/gitlab-org/gitlab/-/issues/559267#note_2689129685).
* If the SHA-256 is required multiple times, it will need to be persisted or
  cached. At the moment we only require the hash one time in order to create the
  provenance statement so this is not a concern.
* Does not address issues such as [Hash artifacts before
  uploading](https://gitlab.com/gitlab-org/gitlab-runner/-/issues/2473).

## Related Links

* [Calculate sha256 digest of artifact on PublishProvenanceService](https://gitlab.com/gitlab-org/gitlab/-/issues/559267)
