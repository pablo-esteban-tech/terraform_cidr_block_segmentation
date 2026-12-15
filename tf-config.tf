terraform {
  required_providers {
    # usado para crear recursos de tipo null_resource y hacer pre-checks, asegurando que la configuración es correcta antes de ejecutar o crear nada
    null = {
      source = "hashicorp/null"
      version = "~> 3.2"
    }
  }

  required_version = "~> 1.0"
}