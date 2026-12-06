variable "nginx_host_port" {
  description = "Host port for Nginx, bound to localhost only"
  type        = number
  default     = 8080
}

variable "flask_image" {
  description = "Flask image name (built locally from app/Dockerfile)"
  type        = string
  default     = "flask-app:latest"
}

variable "network_name" {
  description = "User-defined Docker network name"
  type        = string
  default     = "secure-web-net"
}
