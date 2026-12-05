variable "cluster_name" { type = string }
variable "cluster_version" {
  type    = string
  default = "1.30"
}
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "api_allowed_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint (office/VPN)"
  type        = list(string)
}
variable "node_instance_types" {
  type    = list(string)
  default = ["m6i.large"]
}
variable "node_min_size" {
  type    = number
  default = 2
}
variable "node_max_size" {
  type    = number
  default = 6
}
variable "node_desired_size" {
  type    = number
  default = 3
}
variable "spot_desired_size" {
  type    = number
  default = 0
}
