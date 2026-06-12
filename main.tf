terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.6"
}

provider "aws" {
  region = "us-east-1"
}

# -----------------------------------------------------------------------------
# Variables
# -----------------------------------------------------------------------------

variable "project" {
  description = "Project name prefix used for resource naming"
  type        = string
  default     = "oyd-exercise-8-2"
}

variable "github_org" {
  description = "GitHub organization or username that owns the repo"
  type        = string
  # TODO: replace with your GitHub username/org
  default = "DouglasPrez"
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
  default     = "oyd-exercise-8-2"
}

# -----------------------------------------------------------------------------
# Task 1 - GitHub OIDC Provider
# -----------------------------------------------------------------------------

resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

# -----------------------------------------------------------------------------
# Task 2 - CI runner role with OIDC trust
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "github_oidc_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_org}/${var.github_repo}:ref:refs/heads/main"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ci_runner" {
  name               = "${var.project}-ci-runner"
  assume_role_policy = data.aws_iam_policy_document.github_oidc_trust.json
}

# Minimal permissions for `terraform validate` / `plan` style checks.
data "aws_iam_policy_document" "ci_runner_permissions" {
  statement {
    effect = "Allow"
    actions = [
      "sts:GetCallerIdentity",
      "iam:GetRole",
      "iam:GetPolicy",
      "iam:GetOpenIDConnectProvider",
      "secretsmanager:DescribeSecret",
      "secretsmanager:GetSecretValue"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "ci_runner_inline" {
  name   = "${var.project}-ci-runner-policy"
  role   = aws_iam_role.ci_runner.id
  policy = data.aws_iam_policy_document.ci_runner_permissions.json
}

# -----------------------------------------------------------------------------
# Task 3 - Secrets Manager
# -----------------------------------------------------------------------------

resource "aws_secretsmanager_secret" "db_password" {
  name = "${var.project}-db-password"
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = "changeme-in-rotation"

  lifecycle {
    ignore_changes = [secret_string]
  }
}
