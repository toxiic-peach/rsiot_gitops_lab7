variable "namespace" {
  type        = string
  description = "Namespace варианта 31"
  default     = "gitops31"
}

variable "app_name" {
  type    = string
  default = "telemetry"
}

variable "app_port" {
  type    = number
  default = 8111
}

variable "replicas" {
  type    = number
  default = 3
}

variable "alert_threshold_c" {
  type    = number
  default = 30
}

resource "kubernetes_namespace" "stand" {
  metadata {
    name = var.namespace
    labels = {
      "org.bstu.course"     = "RSIOT"
      "org.bstu.variant"    = "31"
      "org.bstu.student.id" = "230244"
      "org.bstu.slug"       = "230244-v31"
    }
    annotations = {
      "org.bstu.github" = "toxiic-peach"
    }
  }
}

resource "kubernetes_config_map" "telemetry" {
  metadata {
    name      = "${var.app_name}-config"
    namespace = kubernetes_namespace.stand.metadata[0].name
    labels = {
      "app.kubernetes.io/name" = var.app_name
      "org.bstu.course"        = "RSIOT"
      "org.bstu.variant"       = "31"
      "org.bstu.student.id"    = "230244"
      "org.bstu.slug"          = "230244-v31"
    }
  }

  data = {
    APP_PORT          = tostring(var.app_port)
    APP_REPLICAS      = tostring(var.replicas)
    ALERT_THRESHOLD_C = tostring(var.alert_threshold_c)
    METRIC_PREFIX     = "web31_"
    SLO_TARGET        = "99.2"
    SLO_P95_MS        = "440"
  }
}

output "namespace" {
  value = kubernetes_namespace.stand.metadata[0].name
}

output "configmap" {
  value = kubernetes_config_map.telemetry.metadata[0].name
}
