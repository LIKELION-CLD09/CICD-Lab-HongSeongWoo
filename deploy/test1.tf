# 1. 사용할 Provider(플러그인)와 버전 제약 선언
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
    }
  }
}

# 2. Provider 접속 설정
provider "docker" {
  host = "unix:///var/run/docker.sock"
}

# 3. 실제 생성할 인프라 리소스 선언: resource "<타입>" "<로컬 이름>"
resource "docker_network" "lab_net" {
  name = "tf-lab-network"
}

# 4. 생성 결과 값을 터미널에 출력
output "network_name" {
  value = docker_network.lab_net.name
}
