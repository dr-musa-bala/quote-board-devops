variable "project_name" {
  type    = string
  default = "quote-board"
}

variable "aws_region" {
  type    = string
  default = "me-central-1"
}

variable "enable_irsa" {
  type        = bool
  default     = false
  description = "Toggle IAM trust policies from EC2 service (Floci/local) to EKS IRSA OIDC."
}

variable "eks_oidc_provider_arn" {
  type        = string
  default     = ""
  description = "ARN of the EKS IAM OIDC provider (required when enable_irsa = true)."
}

variable "eks_oidc_provider_url" {
  type        = string
  default     = ""
  description = "Issuer URL without https:// (e.g. oidc.eks.me-central-1.amazonaws.com/id/XXXX)."
}

variable "k8s_namespace" {
  type        = string
  default     = "quote-board"
  description = "Kubernetes namespace hosting the API and worker service accounts."
}

variable "vpc_cidr" {
  type        = string
  default     = "10.20.0.0/16"
  description = "CIDR block for the quote-board VPC."
}
