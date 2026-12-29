# Managed by the template: change it there. What a build may load. An image adds
# rules of its own in Dockerfile.rego beside its Dockerfile.
package docker

default allow := false

allow if input.local

# An image with a digest: the same tag may bring another image tomorrow.
allow if input.image.isCanonical

# BuildKit picks the scanner of the SBOM itself, by a tag.
allow if input.image.fullRepo == "docker.io/docker/buildkit-syft-scanner"

# buildx computes a missing checksum, so a rule here cannot see it.
# lint:dockerfile-check does.
allow if input.http.schema == "https"

# A repository at a full commit: a branch or a tag may move.
allow if {
	input.git.schema in ["https", "ssh"]
	input.git.isCommitRef
}

deny_msg contains msg if {
	not allow
	input.image
	msg := sprintf("%s needs a digest: docker buildx imagetools inspect %s", [input.image.ref, input.image.ref])
}

deny_msg contains msg if {
	not allow
	input.git
	msg := sprintf("%s needs https or ssh and #<full hash of a commit>", [input.git.remote])
}

deny_msg contains "a download needs https" if {
	not allow
	not input.image
	not input.git
}

decision := {"allow": allow, "deny_msg": deny_msg}
