terraform {
  backend "s3" {
    bucket  = "ui-api-db-depolyment"
    key     = "dev/layer-1/terraform.tfstate"
    region  = "ap-southeast-2"
    encrypt = true
    #use_lockfile = true
    #profile = "svc-iac-demo"
  }
}