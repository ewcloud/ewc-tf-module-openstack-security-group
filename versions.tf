# Tested with OpenTofu 1.12.12 and 1.13.9. Terraform: not recommended, not tested, may work.
terraform {
  required_version = ">= 1.12.12"
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "3.4.0"
    }
  }
}
