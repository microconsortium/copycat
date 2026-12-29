# Managed by the template: change it there. The targets of every image in
# `images` of docker-bake.hcl: <image>-dev, -test, -release, -export and -check.

# The environment sets the variables; `mise run bake list` shows them all.
variable "REGISTRY" {
  type        = string
  default     = ""
  description = "Registry and path before the image name; empty without one"
}

variable "TAGS" {
  type        = list(string)
  default     = ["local"]
  description = "Tags of the release images"
}

variable "PLATFORMS" {
  type        = list(string)
  default     = []
  description = "Platforms of the release images; empty for the one of the builder"
}

variable "CACHE_FROM" {
  type        = list(string)
  default     = []
  description = "Scopes of the registry cache to read, such as a branch"
}

variable "CACHE_TO" {
  type        = string
  default     = ""
  description = "Scope of the registry cache to write; empty writes none"

  validation {
    condition     = CACHE_TO == "" || REGISTRY != ""
    error_message = "CACHE_TO needs REGISTRY."
  }
}

variable "ATTEST" {
  type        = bool
  default     = false
  description = "Add the provenance and the SBOM to the release images"
}

variable "REVISION" {
  type        = string
  default     = ""
  description = "Commit of the release images"
}

variable "SOURCE_URL" {
  type        = string
  default     = ""
  description = "Address of the repository"
}

variable "SOURCE_DATE_EPOCH" {
  type        = string
  default     = ""
  description = "Time of the commit, which makes the images reproducible"
}

# try() below hides a misspelled field or purpose, so this variable finds both.
# Bake checks variables before it knows the functions. Never set it.
variable "UNKNOWN" {
  default = flatten([
    for name, image in images : concat(
      [for field in keys(image) : "${name}.${field}" if !contains([
        "args", "context", "contexts", "description", "dockerfile",
        "entitlements", "extra-hosts", "network", "no-cache-filter", "path",
        "platforms", "purposes", "resources", "secret", "shm-size", "ssh",
        "ulimits",
      ], field)],
      [for purpose in try(image.purposes, []) : "${name}.purposes.${purpose}"
      if !contains(["dev", "test", "release", "export"], purpose)]
    )
  ])
  description = "Misspelled fields and purposes of the images; always empty"

  validation {
    condition     = length(UNKNOWN) == 0
    error_message = "images has unknown fields or purposes: ${join(", ", UNKNOWN)}."
  }
}

function "ref" {
  params = [name, tag]
  result = "${REGISTRY == "" ? "" : "${REGISTRY}/"}${name}:${tag}"
}

# The images of a purpose. `export` is only for those that name it.
function "names" {
  params = [purpose]
  result = [
    for name, image in images : name
    if contains(try(image.purposes, ["dev", "test", "release"]), purpose)
  ]
}

function "dockerfile" {
  params = [image]
  result = try(image.dockerfile, trimprefix("${image.path}/Dockerfile", "./"))
}

function "cache_from" {
  params = [name, purpose]
  result = [
    for scope in CACHE_FROM :
    { type = "registry", ref = ref("cache", "${name}-${purpose}-${scope}") }
  ]
}

function "cache_to" {
  params = [name, purpose]
  result = CACHE_TO == "" ? [] : [{
    type         = "registry"
    ref          = ref("cache", "${name}-${purpose}-${CACHE_TO}")
    mode         = "max"
    ignore-error = "true"
  }]
}

# The labels of the OCI standard, without the empty ones.
function "labels" {
  params = [name, image]
  result = {
    for key, value in {
      title       = name
      description = try(image.description, "")
      revision    = REVISION
      source      = SOURCE_URL
      created     = SOURCE_DATE_EPOCH == "" ? "" : formattimestamp("YYYY-MM-DD'T'hh:mm:ssZ", parseint(SOURCE_DATE_EPOCH, 10))
    } : "org.opencontainers.image.${key}" => value if value != ""
  }
}

group "default" {
  targets = ["dev"]
}

target "dev" {
  description = "Image for local work, loaded into Docker"
  matrix      = { name = names("dev") }
  name        = "${name}-dev"
  inherits    = ["_${name}"]
  target      = "dev"
  tags        = ["${name}:dev"]
  output      = ["type=docker"]
  cache-from  = cache_from(name, "dev")
}

target "test" {
  description = "Tests in a build, without an image"
  matrix      = { name = names("test") }
  name        = "${name}-test"
  inherits    = ["_${name}"]
  target      = "test"
  output      = ["type=cacheonly"]
  cache-from  = cache_from(name, "test")
  cache-to    = cache_to(name, "test")
}

target "release" {
  description = "Image for the registry"
  matrix      = { name = names("release") }
  name        = "${name}-release"
  inherits    = ["_${name}"]
  target      = "release"
  tags        = [for tag in TAGS : ref(name, tag)]
  platforms   = try(images[name].platforms, PLATFORMS)
  output      = ["type=image${SOURCE_DATE_EPOCH == "" ? "" : ",rewrite-timestamp=true"}"]
  labels      = labels(name, images[name])
  annotations = [for key, value in labels(name, images[name]) : "${key}=${value}"]
  args        = SOURCE_DATE_EPOCH == "" ? {} : { SOURCE_DATE_EPOCH = SOURCE_DATE_EPOCH }
  attest      = ATTEST ? ["type=provenance,mode=max", "type=sbom"] : []
  cache-from  = cache_from(name, "release")
  cache-to    = cache_to(name, "release")
}

target "export" {
  description = "Files of the stage export, in dist/<image>"
  matrix      = { name = names("export") }
  name        = "${name}-export"
  inherits    = ["_${name}"]
  target      = "export"
  output      = ["type=local,dest=dist/${name}"]
}

target "check" {
  description = "Build checks of the Dockerfile"
  matrix      = { name = keys(images) }
  name        = "${name}-check"
  inherits    = ["_${name}"]
  call        = "check"
}

# What the purposes of an image share: every field of `images` that Bake takes.
target "_images" {
  matrix          = { name = keys(images) }
  name            = "_${name}"
  context         = try(images[name].context, ".")
  contexts        = try(images[name].contexts, {})
  dockerfile      = dockerfile(images[name])
  args            = try(images[name].args, {})
  secret          = try(images[name].secret, [])
  ssh             = try(images[name].ssh, [])
  network         = try(images[name].network, null)
  extra-hosts     = try(images[name].extra-hosts, {})
  entitlements    = try(images[name].entitlements, [])
  resources       = try(images[name].resources, {})
  shm-size        = try(images[name].shm-size, null)
  ulimits         = try(images[name].ulimits, [])
  no-cache-filter = try(images[name].no-cache-filter, [])
  # Without strict, an old BuildKit such as 0.25 ignores the policy in silence.
  policy = [{ filename = ".config/bake/policy.rego", strict = true }]
}
