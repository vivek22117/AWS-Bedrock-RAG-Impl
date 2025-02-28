resource "docker_image" "rag_app" {
  name = format("%v:%v", data.terraform_remote_state.dd_sol_rag_ecr_image_uri.outputs.ecr_registry_url, formatdate("YYYY-MM-DD'T'hh-mm-ss", timestamp()))

  build {
    context = "../../pdf-bot/"
    dockerfile = "Dockerfile"
    platform = "linux/amd64"
  }
}

resource "docker_registry_image" "rag_app_image" {
  name          = docker_image.rag_app.name
  keep_remotely = true
}