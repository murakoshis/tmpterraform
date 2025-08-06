# ✅ Terraform Infrastructure TODO List

## 📁 terraform/cdn.tf

* [ ] **CloudFrontディストリビューション** (`aws_cloudfront_distribution.main`) - CDN設定
* [ ] **CloudFront OAC** (`aws_cloudfront_origin_access_control.main`) - オリジンアクセス制御
* [ ] **WAF WebACL** (`aws_wafv2_web_acl.main`) - WAFルールセット
* [ ] **WAF IPセット** (`aws_wafv2_ip_set.allowed`) - 許可IPアドレスリスト（必要に応じて）
* [ ] **WAFルール** (`aws_wafv2_rule_group.main`) - カスタムWAFルール

## 📁 terraform/network.tf

* [x] **VPC** (`aws_vpc.main`) - 仮想プライベートクラウド
* [x] **パブリックサブネット** (`aws_subnet.public_for_alb_1`, `aws_subnet.public_for_alb_2`) - **ALB用**パブリックサブネット（2AZ）
* [x] **プライベートサブネット** (`aws_subnet.private_for_ec2_1`, `aws_subnet.private_for_ec2_2`) - **EC2用**プライベートサブネット（2AZ）
* [x] **インターネットゲートウェイ** (`aws_internet_gateway.gw`) - インターネット接続用
* [x] **NAT Gateway** (`aws_nat_gateway.main`) - プライベートEC2のインターネットアクセス用（必要に応じて）
* [x] **Elastic IP（NAT用）** (`aws_eip.nat`)
* [x] **ルートテーブル（パブリック）** (`aws_route_table.public`) - IGW経由のルート設定
* [x] **ルートテーブル（プライベート）** (`aws_route_table.private`) - NAT経由のルート設定（必要に応じて）
* [x] **ルートテーブル関連付け** (`aws_route_table_association.public_for_alb_1`, `aws_route_table_association.public_for_alb_2`, `aws_route_table_association.private_for_ec2_1`, `aws_route_table_association.private_for_ec2_2`)

## 📁 terraform/compute.tf

* [x] **セキュリティグループ（Java用）** (`aws_security_group.java_app`) - t2.micro用（ALBからのアクセスのみ許可）
* [x] **セキュリティグループ（Dify用）** (`aws_security_group.dify`) - t3.xlarge用（ALBからのアクセスのみ許可）
* [x] **EC2インスタンス（Java）** (`aws_instance.java_app`) - t2.micro（**Private Subnet配置**）
* [x] **EC2インスタンス（Dify）** (`aws_instance.dify`) - t3.micro（**Private Subnet配置**）
* [x] **EC2 IAMロール** (`aws_iam_role.ec2`) - **Session Manager用ポリシー含む**
* [x] **インスタンスプロファイル** (`aws_iam_instance_profile.ec2`)
* [x] **VPCエンドポイント（SSM）** (`aws_vpc_endpoint.ssm`) - Session Manager接続用
* [x] **VPCエンドポイント（SSM Messages）** (`aws_vpc_endpoint.ssmmessages`) - Session Manager接続用
* [x] **VPCエンドポイント（EC2 Messages）** (`aws_vpc_endpoint.ec2messages`) - Session Manager接続用

## 📁 terraform/lb.tf

* [x] **ALBセキュリティグループ** (`aws_security_group.alb`) - ALB用セキュリティグループ ✅ **compute.tfで作成済み**
* [ ] **Application Load Balancer** (`aws_lb.main`) - **パブリックサブネット配置**
* [ ] **ALBターゲットグループ（Java）** (`aws_lb_target_group.java_app`) - Java App用ターゲットグループ
* [ ] **ALBターゲットグループ（Dify）** (`aws_lb_target_group.dify`) - Dify用ターゲットグループ
* [ ] **ALBリスナー（HTTP）** (`aws_lb_listener.http`) - HTTPリダイレクト用
* [ ] **ALBリスナー（HTTPS）** (`aws_lb_listener.https`) - HTTPSエントリーポイント
* [ ] **ALBリスナールール（Java）** (`aws_lb_listener_rule.java_app`) - `/java/*` → Java App
* [ ] **ALBリスナールール（Dify）** (`aws_lb_listener_rule.dify`) - `/dify/*` → Dify
* [ ] **ターゲットアタッチメント（Java）** (`aws_lb_target_group_attachment.java_app`) - EC2登録
* [ ] **ターゲットアタッチメント（Dify）** (`aws_lb_target_group_attachment.dify`) - EC2登録

## 📋 追加検討事項

* [ ] **outputs.tf** - 作成したリソースのALB DNS名やPrivate IPを出力
* [x] **variables.tf** - 全体の変数定義ファイル ✅ **作成済み（現在はハードコード）**
* [ ] **terraform.tfvars** - 各種変数の値設定
* [ ] **モニタリング設定** - CloudWatchアラームやログ出力（任意）
* [ ] **バックアップ設定** - EC2スナップショットの自動化（任意）
* [ ] **踏み台サーバ** or **SSM接続対応**（オプション）
