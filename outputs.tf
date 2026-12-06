output "nginx_url" {
  description = "Public entry point, via Nginx only"
  value       = "http://127.0.0.1:${var.nginx_host_port}"
}

output "flask_container" {
  description = "Flask container name (private, reachable only inside the network)"
  value       = docker_container.flask_app.name
}

output "network_name" {
  description = "User-defined Docker network"
  value       = docker_network.secure_web_net.name
}

output "nginx_log_volume" {
  description = "Named volume holding Nginx logs"
  value       = docker_volume.nginx_logs.name
}
