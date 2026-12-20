variable "aws_region" {
  type        = string
  default     = "me-central-1"
  description = "AWS region for the foundation stack"
}

variable "project_name" {
  type        = string
  default     = "quote-board"
  description = "Prefix used for naming and tagging resources"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.20.0.0/16"
  description = "IPv4 CIDR block for the VPC"
}
