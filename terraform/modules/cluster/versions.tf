terraform {
  # El módulo aprovisiona Kubernetes mediante el provider Kind.
  required_providers {
    kind = {
      source = "tehcyx/kind"
    }
  }
}