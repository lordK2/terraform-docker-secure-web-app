from flask import Flask, jsonify, request
import socket
import time

app = Flask(__name__)
STARTED = time.time()


@app.route("/")
def index():
    return jsonify(
        {
            "service": "flask-app",
            "message": "Hello from Flask, served through Nginx",
            "host": socket.gethostname(),
            "uptime_seconds": round(time.time() - STARTED, 1),
        }
    )


@app.route("/health")
def health():
    return jsonify({"status": "ok", "service": "flask-app"}), 200


@app.route("/api/info")
def info():
    return jsonify(
        {
            "service": "flask-app",
            "client": request.remote_addr,
            "user_agent": request.headers.get("User-Agent", ""),
        }
    )


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
