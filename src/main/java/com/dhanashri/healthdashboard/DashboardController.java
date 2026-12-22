package com.dhanashri.healthdashboard;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.lang.management.ManagementFactory;
import java.net.InetAddress;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@RestController
public class DashboardController {

    @Value("${app.name:DevOps Health Dashboard}")
    private String appName;

    @Value("${app.version:1.0.0}")
    private String appVersion;

    @Value("${app.environment:local}")
    private String environment;

    // Home page (attractive dashboard) is served from static/index.html

    @GetMapping("/health")
    public Map<String, Object> health() {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("status", "UP");
        body.put("application", appName);
        body.put("version", appVersion);
        body.put("environment", environment);
        body.put("timestamp", Instant.now().toString());
        return body;
    }

    @GetMapping("/api/info")
    public Map<String, Object> info() throws Exception {
        Runtime runtime = Runtime.getRuntime();
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("application", appName);
        body.put("version", appVersion);
        body.put("environment", environment);
        body.put("hostname", InetAddress.getLocalHost().getHostName());
        body.put("javaVersion", System.getProperty("java.version"));
        body.put("uptimeSeconds", ManagementFactory.getRuntimeMXBean().getUptime() / 1000);
        body.put("availableProcessors", runtime.availableProcessors());
        body.put("maxMemoryMb", runtime.maxMemory() / (1024 * 1024));
        body.put("timestamp", Instant.now().toString());
        return body;
    }

    @GetMapping("/api/pipeline")
    public Map<String, Object> pipeline() {
        return Map.of(
                "project", appName,
                "flow", "GitHub -> Jenkins -> Maven -> SonarQube -> Docker Hub -> Kubernetes",
                "stages", List.of(
                        "Git Checkout",
                        "Code Compile",
                        "SonarQube Analysis",
                        "Build and Test",
                        "Docker Build",
                        "Push to Docker Hub",
                        "Deploy to Kubernetes"
                )
        );
    }
}
