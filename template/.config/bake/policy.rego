# Managed by the template: change it there. What a build may load. An image adds
# rules of its own in Dockerfile.rego beside its Dockerfile.
package docker

default allow := false

allow if input.local

# An image with a digest: the same tag may bring another image tomorrow.
allow if input.image.isCanonical

# BuildKit picks the scanner of the SBOM itself, by a tag.
allow if input.image.fullRepo == "docker.io/docker/buildkit-syft-scanner"

# A download with a checksum.
allow if {
	input.http.schema == "https"
	input.http.checksum != ""
}

# A repository over HTTPS or SSH.
allow if input.git.schema in ["https", "ssh"]

deny_msg contains msg if {
	not allow
	input.image
	msg := sprintf("%s needs a digest: docker buildx imagetools inspect %s", [input.image.ref, input.image.ref])
}

deny_msg contains "a download needs https and ADD --checksum" if {
	not allow
	not input.image
}

decision := {"allow": allow, "deny_msg": deny_msg}
