terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0.2"
    }
  }
}

provider "docker" {}

# One user-defined network shared by both containers.
resource "docker_network" "secure_web_net" {
  name   = var.network_name
  driver = "bridge"
}

# Named volume for Nginx access/error logs, so logs survive a container recreate.
resource "docker_volume" "nginx_logs" {
  name = "nginx-logs"
}

# Flask image, built from app/Dockerfile (not pulled from a registry).
resource "docker_image" "flask_app" {
  name = var.flask_image
  build {
    context    = "${path.module}/app"
    dockerfile = "Dockerfile"
    tag        = [var.flask_image]
  }
}

resource "docker_image" "nginx" {
  name = "nginx:1.27-alpine"
}

# Flask: private. No host port is published, so it is only reachable
# from inside the custom network, by its container name.
resource "docker_container" "flask_app" {
  name  = "flask-app"
  image = docker_image.flask_app.image_id

  # Explicitly match what the provider records in state ("bridge").
  # Without this, the second terraform plan diffs network_mode
  # bridge -> null and wants to replace the container.
  network_mode = "bridge"

  networks_advanced {
    name = docker_network.secure_web_net.name
  }

  healthcheck {
    test         = ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')"]
    interval     = "10s"
    timeout      = "3s"
    start_period = "5s"
    retries      = 3
  }
}

# Nginx: the only container exposed to the host, on 127.0.0.1:8080.
# Its config is bind-mounted, so it can be changed without rebuilding.
resource "docker_container" "nginx" {
  name  = "nginx-proxy"
  image = docker_image.nginx.image_id

  # See flask_app above: pin network_mode so the second plan is clean.
  network_mode = "bridge"

  ports {
    internal = 80
    external = var.nginx_host_port
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name = docker_network.secure_web_net.name
  }

  volumes {
    host_path      = abspath("${path.module}/nginx/nginx.conf")
    container_path = "/etc/nginx/conf.d/default.conf"
    read_only      = true
  }

  volumes {
    volume_name    = docker_volume.nginx_logs.name
    container_path = "/var/log/nginx"
  }

  depends_on = [docker_container.flask_app]

  healthcheck {
    test         = ["CMD", "wget", "-q", "-O", "/dev/null", "http://localhost/health"]
    interval     = "10s"
    timeout      = "3s"
    start_period = "5s"
    retries      = 3
  }
}
