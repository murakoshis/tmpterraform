provider "aws" {
  region = "ap-northeast-1"
}

# CloudFront関連リソース（ACM証明書、WAF）用のプロバイダー
# CloudFrontはグローバルサービスですが、関連リソースはus-east-1に作成する必要があります
provider "aws" {
  alias  = "us-east-1"
  region = "us-east-1"
}
