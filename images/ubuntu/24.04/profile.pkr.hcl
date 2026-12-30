packer {
  required_version = "= 1.16.3"
}

variable "image_version" {
  type        = string
  description = "Immutable release number for the Ubuntu Server AMD64 base image."
  validation {
    condition     = can(regex("^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)$", var.image_version))
    error_message = "Use a numeric major.minor.patch image version."
  }
}

locals {
  image_name = "ubuntu-server-24.04-amd64-base-${var.image_version}"
}
