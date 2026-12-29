variable "aws_region" {
  description = "AWS region to use for Terraform operations."
  type        = string
  default     = "eu-north-1"
}

variable "email" {
  description = "Email to subscribe to the demo notifications"
  type        = string
  validation {
    condition     = can(regex("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", trimspace(var.email)))
    error_message = "Enter one email address, for example name@example.com."
  }
}
