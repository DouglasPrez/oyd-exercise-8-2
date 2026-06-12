output "ci_runner_role_arn" {
  description = "ARN of the IAM role assumed by the GitHub Actions CI workflow via OIDC"
  value       = aws_iam_role.ci_runner.arn
}

output "db_password_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the DB connection string"
  value       = aws_secretsmanager_secret.db_password.arn
}
